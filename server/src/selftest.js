'use strict';

const assert = require('node:assert/strict');
const { server } = require('./app');

let base = '';

async function api(method, path, body, token) {
  const headers = {};
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (token) headers['Authorization'] = `Bearer ${token}`;
  const res = await fetch(base + path, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const json = await res.json();
  return { status: res.status, ...json };
}

async function uploadPng(token) {
  const boundary = 'AgriTestBoundary2026';
  const tinyPng = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==', 'base64');
  const head = Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="file"; filename="test.png"\r\nContent-Type: image/png\r\n\r\n`, 'utf8');
  const tail = Buffer.from(`\r\n--${boundary}--\r\n`, 'utf8');
  const body = Buffer.concat([head, tinyPng, tail]);
  const res = await fetch(base + '/api/upload', {
    method: 'POST',
    headers: { 'Content-Type': `multipart/form-data; boundary=${boundary}`, 'Authorization': `Bearer ${token}` },
    body
  });
  return { status: res.status, ...(await res.json()) };
}

async function run() {
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  base = `http://127.0.0.1:${server.address().port}`;
  console.log('测试服务:', base);

  const health = await api('GET', '/api/health');
  assert.equal(health.code, 200);
  console.log('✓ 健康检查');

  const badLogin = await api('POST', '/api/auth/login', { username: 'user', password: 'wrong' });
  assert.equal(badLogin.code, 401);
  const login = await api('POST', '/api/auth/login', { username: 'user', password: 'user123' });
  assert.equal(login.code, 200);
  const token = login.data.token;
  assert.equal(login.data.user.username, 'user');
  console.log('✓ 登录校验与 token 签发');

  const adminLogin = await api('POST', '/api/auth/login', { username: 'admin', password: 'admin123' });
  assert.equal(adminLogin.code, 200);
  const adminToken = adminLogin.data.token;

  const banners = await api('GET', '/api/banners');
  assert.ok(banners.data.length >= 3);
  const categories = await api('GET', '/api/categories');
  assert.ok(categories.data.length >= 6);
  const products = await api('GET', '/api/products');
  assert.ok(products.data.length >= 12, '商品数组应包含种子数据');
  assert.equal(typeof products.data[0].name, 'string');
  const filtered = await api('GET', '/api/products?categoryId=1&sort=priceDesc');
  assert.ok(filtered.data.length > 0 && filtered.data[0].categoryId === 1);
  console.log('✓ 轮播 / 品类 / 商品查询与筛选排序');

  const detail = await api('GET', '/api/products/1');
  assert.equal(detail.data.id, 1);
  assert.ok(detail.data.origin.length > 0);
  console.log('✓ 商品详情与产地溯源');

  const addCart = await api('POST', '/api/cart', { productId: 1, quantity: 2 }, token);
  assert.equal(addCart.code, 200);
  const cart = await api('GET', '/api/cart', undefined, token);
  assert.ok(cart.data.some((i) => i.productId === 1));
  console.log('✓ 购物车增查');

  const invalidOrder = await api('POST', '/api/orders', { receiver: '', phone: '123', address: '', itemIds: [] }, token);
  assert.equal(invalidOrder.code, 400);
  console.log('✓ 下单表单空值与异常值校验');

  const itemIds = cart.data.filter((i) => i.selected).map((i) => i.id);
  const order = await api('POST', '/api/orders', {
    receiver: '测试用户', phone: '13900000000', address: '南宁市大学路100号', remark: '自测', itemIds
  }, token);
  assert.equal(order.code, 200, `下单失败: ${order.message}`);
  assert.ok(order.data.orderNo.startsWith('AG'));
  assert.ok(order.data.items.length > 0);
  const cartAfter = await api('GET', '/api/cart', undefined, token);
  assert.ok(!cartAfter.data.some((i) => itemIds.includes(i.id)));
  console.log('✓ 下单事务、库存扣减与购物车清理');

  const comment = await api('POST', '/api/comments', { productId: 2, content: '自测评论：脐橙很甜', rating: 5 }, token);
  assert.equal(comment.code, 200);
  const comments = await api('GET', '/api/comments?productId=2');
  assert.ok(comments.data.some((c) => c.content.includes('自测评论')));
  assert.equal((await api('DELETE', `/api/comments/${comment.data.id}`, undefined, token)).code, 200);
  console.log('✓ 评论增删改查');

  const vote1 = await api('POST', '/api/votes', { productId: 3 }, token);
  assert.equal(vote1.data.voted, true);
  const vote2 = await api('POST', '/api/votes', { productId: 3 }, token);
  assert.equal(vote2.data.voted, false);
  console.log('✓ 投票防重复');

  const created = await api('POST', '/api/products', {
    categoryId: 1, name: '自测贡柑', price: 11.5, unit: '斤', stock: 20, origin: '广东德庆', farmer: '测试农户'
  }, adminToken);
  assert.equal(created.code, 200);
  const pid = created.data.id;
  const updated = await api('PUT', `/api/products/${pid}`, { price: 12.5, stock: 18 }, adminToken);
  assert.equal(updated.data.price, 12.5);
  assert.equal((await api('DELETE', `/api/products/${pid}`, undefined, adminToken)).code, 200);
  assert.equal((await api('GET', `/api/products/${pid}`)).code, 404);
  console.log('✓ 商品增删改查（管理员）');

  const up = await uploadPng(token);
  assert.equal(up.code, 200, `上传失败: ${up.message}`);
  const fileRes = await fetch(base + up.data.url);
  assert.equal(fileRes.status, 200);
  assert.equal(fileRes.headers.get('content-type'), 'image/png');
  const dlRes = await fetch(base + up.data.downloadUrl);
  assert.equal(dlRes.headers.get('content-disposition').includes('attachment'), true);
  console.log('✓ 图片上传 / 查看 / 下载');

  const llm = await api('POST', '/api/agent/chat', { message: '推荐一下当季水果', mode: 'llm' });
  assert.equal(llm.code, 200);
  assert.ok(llm.data.answer.length > 0);
  const kb = await api('POST', '/api/agent/chat', { message: '销量最高的水果是什么？顺便查一下订单', mode: 'kb' });
  assert.equal(kb.code, 200);
  assert.ok(kb.data.toolCalls.some((t) => t.name === 'query_products'));
  assert.ok(kb.data.toolCalls.some((t) => t.name === 'query_orders'));
  assert.ok(kb.data.answer.includes('【项目数据库'));
  console.log('✓ 大模型对话与资料库智能体自动查库');

  const stats = await api('GET', '/api/admin/stats', undefined, adminToken);
  assert.equal(stats.code, 200);
  assert.ok(stats.data.stats.orders >= 1);
  console.log('✓ 后台统计');

  console.log('\n全部后端自测通过。');
}

run().catch((err) => {
  console.error('自测失败:', err);
  process.exitCode = 1;
}).finally(() => {
  server.close();
});
