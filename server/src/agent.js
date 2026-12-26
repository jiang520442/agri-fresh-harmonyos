'use strict';

const fs = require('node:fs');
const path = require('node:path');
const config = require('./config');
const { db } = require('./db');

const KNOWLEDGE_DIR = path.join(__dirname, '..', 'knowledge');

function loadKnowledge() {
  if (!fs.existsSync(KNOWLEDGE_DIR)) return [];
  return fs.readdirSync(KNOWLEDGE_DIR)
    .filter((f) => /\.(txt|md)$/i.test(f))
    .map((f) => ({
      name: f,
      content: fs.readFileSync(path.join(KNOWLEDGE_DIR, f), 'utf8')
    }));
}

function searchKnowledge(question) {
  const docs = loadKnowledge();
  const keywords = question.replace(/[^\u4e00-\u9fa5A-Za-z0-9]/g, '')
    .match(/.{1,2}/g) || [];
  const hits = [];
  for (const doc of docs) {
    const lines = doc.content.split(/\r?\n/).filter((l) => l.trim().length > 0);
    for (const line of lines) {
      const score = keywords.reduce((acc, k) => acc + (line.includes(k) ? 1 : 0), 0);
      if (score > 0) hits.push({ doc: doc.name, line: line.trim(), score });
    }
  }
  return hits.sort((a, b) => b.score - a.score).slice(0, 3);
}

function queryProducts(question) {
  let sql = 'SELECT id, name, price, unit, stock, origin, farmer, harvest_date, sales FROM products WHERE status = 1';
  const params = [];
  const cat = /水果/.test(question) ? 1 : /蔬菜/.test(question) ? 2 : /特产|鸡蛋|蜂蜜/.test(question) ? 4 : /粮油|大米|米/.test(question) ? 5 : 0;
  if (cat > 0) {
    sql += ' AND category_id = ?';
    params.push(cat);
  }
  if (/最贵|价格最高/.test(question)) {
    sql += ' ORDER BY price DESC LIMIT 3';
  } else if (/最便宜|低价|实惠/.test(question)) {
    sql += ' ORDER BY price ASC LIMIT 3';
  } else if (/销量|热销|卖得最好|人气/.test(question)) {
    sql += ' ORDER BY sales DESC LIMIT 3';
  } else if (/库存/.test(question)) {
    sql += ' ORDER BY stock ASC LIMIT 3';
  } else {
    const name = (/苹果|脐橙|葡萄|草莓|番茄|黄瓜|娃娃菜|洋葱|鸡蛋|蜂蜜|大米|果盘/.exec(question) || [])[0];
    if (name) {
      sql += ' AND name LIKE ?';
      params.push(`%${name}%`);
    } else {
      sql += ' ORDER BY sales DESC LIMIT 3';
    }
  }
  return db.prepare(sql).all(...params);
}

function queryOrders(question) {
  const sql = `SELECT o.order_no, o.receiver, o.total_amount, o.status, o.created_at,
    (SELECT GROUP_CONCAT(oi.product_name || ' x' || oi.quantity) FROM order_items oi WHERE oi.order_id = o.id) AS items
    FROM orders o ORDER BY o.id DESC LIMIT 5`;
  const rows = db.prepare(sql).all();
  if (/我的|用户/.test(question)) return rows.slice(0, 3);
  return rows.slice(0, 2);
}

function queryStats() {
  const products = db.prepare('SELECT COUNT(*) AS c FROM products WHERE status = 1').get().c;
  const orders = db.prepare('SELECT COUNT(*) AS c FROM orders').get().c;
  const amount = db.prepare('SELECT COALESCE(SUM(total_amount), 0) AS s FROM orders').get().s;
  const users = db.prepare('SELECT COUNT(*) AS c FROM users').get().c;
  const comments = db.prepare('SELECT COUNT(*) AS c FROM comments').get().c;
  const votes = db.prepare('SELECT COUNT(*) AS c FROM votes').get().c;
  return { products, orders, amount: Number(amount).toFixed(2), users, comments, votes };
}

function productBrief() {
  const rows = db.prepare('SELECT name, price, unit, stock, origin, sales FROM products WHERE status = 1 ORDER BY id').all();
  return rows.map((p) => `- ${p.name}：¥${p.price.toFixed(2)}/${p.unit}，库存 ${p.stock}，产地 ${p.origin}，累计销量 ${p.sales}`).join('\n');
}

// 客户端 Text 组件不解析 Markdown，去除常见标记以保证气泡内显示整洁
function plainText(text) {
  return String(text || '')
    .replace(/```[\s\S]*?```/g, '')
    .replace(/\*\*|__|`|#{1,6}\s*/g, '')
    .trim();
}

// 调用 OpenAI 兼容大模型接口（当前默认接入 DeepSeek）
async function callLlmApi({ system, user, history, timeoutMs = 30000 }) {
  if (!config.llmBaseUrl || !config.llmApiKey) {
    return { ok: false, text: '', error: '未配置 LLM_BASE_URL / LLM_API_KEY' };
  }
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const safeHistory = (Array.isArray(history) ? history : [])
      .filter((m) => m && (m.role === 'user' || m.role === 'assistant') && typeof m.content === 'string')
      .slice(-6)
      .map((m) => ({ role: m.role, content: m.content.slice(0, 1000) }));
    const resp = await fetch(`${config.llmBaseUrl.replace(/\/$/, '')}/chat/completions`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${config.llmApiKey}` },
      body: JSON.stringify({
        model: config.llmModel,
        temperature: 0.6,
        max_tokens: 700,
        messages: [
          { role: 'system', content: system },
          ...safeHistory,
          { role: 'user', content: user }
        ]
      }),
      signal: controller.signal
    });
    if (!resp.ok) {
      const body = await resp.text();
      return { ok: false, text: '', error: `HTTP ${resp.status} ${body.slice(0, 120)}` };
    }
    const json = await resp.json();
    const text = json?.choices?.[0]?.message?.content;
    if (typeof text !== 'string' || text.trim().length === 0) {
      return { ok: false, text: '', error: '模型返回内容为空' };
    }
    return { ok: true, text: text.trim(), error: '' };
  } catch (e) {
    return { ok: false, text: '', error: e.message || String(e) };
  } finally {
    clearTimeout(timer);
  }
}

async function chat(message, mode, history) {
  const question = String(message || '').trim();
  if (!question) throw new Error('提问内容不能为空');

  if (mode === 'kb') {
    const toolCalls = [];
    const sections = [];
    const products = queryProducts(question);
    toolCalls.push({ name: 'query_products', summary: `查询项目自有商品库，命中 ${products.length} 条` });
    if (products.length > 0) {
      const lines = products.map((p) =>
        `- ${p.name}：¥${p.price.toFixed(2)}/${p.unit}，库存 ${p.stock}，产地 ${p.origin}（农户：${p.farmer}，采摘 ${p.harvest_date}），累计销量 ${p.sales}`
      );
      sections.push('【项目数据库 · 商品表】\n' + lines.join('\n'));
    }

    if (/订单|下单|物流|发货/.test(question)) {
      const orders = queryOrders(question);
      toolCalls.push({ name: 'query_orders', summary: `查询订单表，返回 ${orders.length} 条` });
      sections.push('【项目数据库 · 订单表】\n' + orders.map((o) =>
        `- ${o.order_no}｜${o.receiver}｜¥${Number(o.total_amount).toFixed(2)}｜${o.status}｜${o.items || '无明细'}`
      ).join('\n'));
    }

    if (/统计|概况|多少|总数|运营|数据/.test(question)) {
      const stats = queryStats();
      toolCalls.push({ name: 'query_stats', summary: '统计商品、订单、用户与互动总数' });
      sections.push(`【项目数据库 · 运营统计】在售商品 ${stats.products} 种，订单 ${stats.orders} 笔，累计成交额 ¥${stats.amount}，注册用户 ${stats.users} 人，评论 ${stats.comments} 条，投票 ${stats.votes} 次。`);
    }

    const kbHits = searchKnowledge(question);
    toolCalls.push({ name: 'search_knowledge', summary: `检索资料库，命中 ${kbHits.length} 段` });
    if (kbHits.length > 0) {
      sections.push('【资料库命中】\n' + kbHits.map((h) => `- (${h.doc}) ${h.line}`).join('\n'));
    }

    if (sections.length === 0) {
      sections.push('【结论】资料库与商品库中未检索到直接匹配的内容，可尝试询问具体品类、商品名、价格、销量或订单。');
    }

    const rawEvidence = sections.join('\n\n');
    const llm = await callLlmApi({
      system: '你是「助农果蔬直采平台」的资料库智能体。用户提问后，系统已自动调用项目自有 SQLite 数据库和资料库，检索结果附在用户消息中。请严格依据这些真实检索结果用中文作答，不得编造未出现的数据；回答简洁、有条理，先给出结论，再简要说明依据；不要重复粘贴整段原始数据。使用纯文本，禁止使用 ** 加粗、# 标题、代码块等 Markdown 符号，可用「1.」「-」分点。',
      user: `用户问题：${question}\n\n【自动调用工具返回的真实数据】\n${rawEvidence}`,
      history
    });

    const answer = llm.ok
      ? `已自动调用项目自有数据库与资料库，为你整理如下：\n\n${plainText(llm.text)}\n\n---\n【查库依据】\n${rawEvidence}`
      : `已根据你的问题自动调用项目自有数据库与资料库：\n\n${rawEvidence}`;

    return {
      answer,
      mode: 'kb',
      toolCalls,
      sources: kbHits.map((h) => h.doc),
      llmProvider: llm.ok ? config.llmModel : 'local-fallback'
    };
  }

  const llm = await callLlmApi({
    system: `你是「助农果蔬直采平台」的选购助手，基于平台真实在售商品为用户提供挑选建议、产地溯源说明与下单指导。回答用中文，简洁亲切，价格、库存、产地必须与下表一致，不得编造。平台实际业务流程为：浏览商品 → 加入购物车 → 结算页填写收货人、手机号、地址、备注并提交订单 → 订单页查看状态；平台不提供在线支付、配送时间选择与物流跟踪功能，不要描述这些不存在的环节。使用纯文本，禁止使用 ** 加粗、# 标题、代码块等 Markdown 符号，可用「1.」「-」分点。\n\n【平台在售商品】\n${productBrief()}`,
    user: question,
    history
  });

  if (llm.ok) {
    return { answer: plainText(llm.text), mode: 'llm', toolCalls: [], sources: [], llmProvider: config.llmModel };
  }

  const products = queryProducts(question);
  let answer = `本地演示模式（${llm.error}）：当前由内置规则引擎作答。`;
  if (products.length > 0) {
    answer += `\n\n结合平台商品数据，为你推荐：\n${products.map((p) => `- ${p.name} ¥${p.price.toFixed(2)}/${p.unit}（${p.origin}）`).join('\n')}\n\n提示：切换到「资料库智能体」可查看自动查库的完整调用轨迹。`;
  } else {
    answer += '\n\n我可以回答果蔬价格、产地溯源、下单流程、订单状态等问题，例如问「销量最高的水果是什么」。';
  }
  return { answer, mode: 'llm', toolCalls: [], sources: [], llmProvider: 'local-fallback' };
}

module.exports = { chat, queryProducts, queryOrders, queryStats, searchKnowledge };
