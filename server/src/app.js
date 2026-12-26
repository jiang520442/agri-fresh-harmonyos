'use strict';

const http = require('node:http');
require('./config');
const { db, verifyPassword, hashPassword } = require('./db');
const {
  sendJson, readJsonBody, parseMultipart, saveUploadedFile,
  serveUpload, createToken, getAuthUser, parseUrl
} = require('./http');
const agent = require('./agent');

const PORT = Number(process.env.PORT || 3000);
const HOST = process.env.HOST || '0.0.0.0';

function ok(res, data, message = 'ok') {
  sendJson(res, 200, { code: 200, message, data });
}

function fail(res, status, message) {
  sendJson(res, status, { code: status, message });
}

function requireUser(req, res) {
  const user = getAuthUser(req, db);
  if (!user) {
    fail(res, 401, '请先登录或登录已过期');
    return null;
  }
  return user;
}

function requireAdmin(req, res) {
  const user = requireUser(req, res);
  if (!user) return null;
  if (user.role !== 'admin') {
    fail(res, 403, '需要管理员权限');
    return null;
  }
  return user;
}

function formatProduct(row) {
  if (!row) return null;
  return {
    id: row.id,
    categoryId: row.category_id,
    categoryName: row.category_name || '',
    name: row.name,
    price: row.price,
    unit: row.unit,
    stock: row.stock,
    origin: row.origin,
    farmer: row.farmer,
    harvestDate: row.harvest_date,
    imageUrl: row.image_url,
    description: row.description,
    sales: row.sales,
    status: row.status,
    voteCount: Number(db.prepare('SELECT COUNT(*) AS c FROM votes WHERE product_id = ?').get(row.id).c),
    commentCount: Number(db.prepare('SELECT COUNT(*) AS c FROM comments WHERE product_id = ?').get(row.id).c)
  };
}

function productById(id) {
  const row = db.prepare(`SELECT p.*, c.name AS category_name
    FROM products p LEFT JOIN categories c ON c.id = p.category_id WHERE p.id = ?`).get(id);
  return formatProduct(row);
}

function cartList(userId) {
  const rows = db.prepare(`SELECT ci.id, ci.product_id, ci.quantity, ci.selected,
    p.name, p.price, p.unit, p.stock, p.image_url, p.origin
    FROM cart_items ci JOIN products p ON p.id = ci.product_id
    WHERE ci.user_id = ? ORDER BY ci.id DESC`).all(userId);
  return rows.map((r) => ({
    id: r.id,
    productId: r.product_id,
    name: r.name,
    price: r.price,
    unit: r.unit,
    stock: r.stock,
    quantity: r.quantity,
    selected: r.selected === 1,
    imageUrl: r.image_url,
    origin: r.origin,
    subtotal: Number((r.price * r.quantity).toFixed(2))
  }));
}

function orderDetail(orderId) {
  const o = db.prepare(`SELECT o.*, u.username FROM orders o
    LEFT JOIN users u ON u.id = o.user_id WHERE o.id = ?`).get(orderId);
  if (!o) return null;
  const items = db.prepare('SELECT * FROM order_items WHERE order_id = ?').all(orderId).map((i) => ({
    id: i.id,
    productId: i.product_id,
    productName: i.product_name,
    price: i.price,
    quantity: i.quantity,
    subtotal: i.subtotal
  }));
  return {
    id: o.id,
    orderNo: o.order_no,
    userId: o.user_id,
    username: o.username,
    totalAmount: o.total_amount,
    receiver: o.receiver,
    phone: o.phone,
    address: o.address,
    remark: o.remark,
    status: o.status,
    createdAt: o.created_at,
    items
  };
}

async function handle(req, res) {
  const url = parseUrl(req);
  const pathname = url.pathname;
  const method = req.method.toUpperCase();

  if (method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS'
    });
    res.end();
    return;
  }

  if (method === 'GET' && (pathname.startsWith('/uploads/') || pathname.startsWith('/api/files/'))) {
    const filename = pathname.split('/').pop();
    serveUpload(res, decodeURIComponent(filename), url.searchParams.get('download') === '1');
    return;
  }

  if (method === 'GET' && pathname === '/api/health') {
    ok(res, { status: 'running', time: new Date().toISOString(), node: process.version });
    return;
  }

  // 认证模块
  if (method === 'POST' && pathname === '/api/auth/login') {
    const body = await readJsonBody(req);
    const username = String(body.username || '').trim();
    const password = String(body.password || '');
    if (!username || !password) return fail(res, 400, '用户名和密码不能为空');
    const user = db.prepare('SELECT * FROM users WHERE username = ?').get(username);
    if (!user || !verifyPassword(password, user.password_hash)) return fail(res, 401, '用户名或密码错误');
    return ok(res, {
      token: createToken(user),
      user: {
        id: user.id, username: user.username, avatarUrl: user.avatar_url,
        phone: user.phone, role: user.role, createdAt: user.created_at
      }
    }, '登录成功');
  }

  if (method === 'POST' && pathname === '/api/auth/register') {
    const body = await readJsonBody(req);
    const username = String(body.username || '').trim();
    const password = String(body.password || '');
    const phone = String(body.phone || '').trim();
    if (username.length < 3 || username.length > 20) return fail(res, 400, '用户名需为 3-20 个字符');
    if (password.length < 6) return fail(res, 400, '密码不能少于 6 位');
    if (phone && !/^1[3-9]\d{9}$/.test(phone)) return fail(res, 400, '手机号格式不正确');
    const exists = db.prepare('SELECT id FROM users WHERE username = ?').get(username);
    if (exists) return fail(res, 409, '用户名已存在');
    const info = db.prepare('INSERT INTO users (username, password_hash, avatar_url, phone, role, created_at) VALUES (?, ?, ?, ?, ?, ?)')
      .run(username, hashPassword(password), '', phone, 'user', new Date().toISOString());
    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(Number(info.lastInsertRowid));
    return ok(res, {
      token: createToken(user),
      user: { id: user.id, username: user.username, avatarUrl: user.avatar_url, phone: user.phone, role: user.role }
    }, '注册成功');
  }

  if (method === 'GET' && pathname === '/api/auth/me') {
    const user = requireUser(req, res);
    if (!user) return;
    return ok(res, {
      id: user.id, username: user.username, avatarUrl: user.avatar_url,
      phone: user.phone, role: user.role, createdAt: user.created_at
    });
  }

  if (method === 'PUT' && pathname === '/api/auth/avatar') {
    const user = requireUser(req, res);
    if (!user) return;
    const body = await readJsonBody(req);
    const avatarUrl = String(body.avatarUrl || '').trim();
    if (!avatarUrl.startsWith('/uploads/')) return fail(res, 400, '头像路径无效');
    db.prepare('UPDATE users SET avatar_url = ? WHERE id = ?').run(avatarUrl, user.id);
    return ok(res, { avatarUrl }, '头像已更新');
  }

  // 轮播与品类
  if (method === 'GET' && pathname === '/api/banners') {
    const rows = db.prepare('SELECT * FROM banners ORDER BY sort_order ASC').all();
    return ok(res, rows.map((b) => ({
      id: b.id, title: b.title, subtitle: b.subtitle, imageUrl: b.image_url,
      linkProductId: b.link_product_id, sortOrder: b.sort_order
    })));
  }

  if (method === 'GET' && pathname === '/api/categories') {
    const rows = db.prepare('SELECT * FROM categories ORDER BY sort_order ASC').all();
    return ok(res, rows.map((c) => ({ id: c.id, name: c.name, icon: c.icon, sortOrder: c.sort_order })));
  }

  // 商品 CRUD
  if (pathname === '/api/products' && method === 'GET') {
    const categoryId = url.searchParams.get('categoryId');
    const keyword = (url.searchParams.get('keyword') || '').trim();
    const sort = url.searchParams.get('sort') || 'default';
    let sql = 'SELECT p.*, c.name AS category_name FROM products p LEFT JOIN categories c ON c.id = p.category_id WHERE p.status = 1';
    const params = [];
    if (categoryId && /^\d+$/.test(categoryId)) {
      sql += ' AND p.category_id = ?';
      params.push(Number(categoryId));
    }
    if (keyword) {
      sql += ' AND (p.name LIKE ? OR p.origin LIKE ? OR p.description LIKE ?)';
      const like = `%${keyword}%`;
      params.push(like, like, like);
    }
    if (sort === 'priceAsc') sql += ' ORDER BY p.price ASC';
    else if (sort === 'priceDesc') sql += ' ORDER BY p.price DESC';
    else if (sort === 'sales') sql += ' ORDER BY p.sales DESC';
    else sql += ' ORDER BY p.id ASC';
    const rows = db.prepare(sql).all(...params);
    return ok(res, rows.map(formatProduct));
  }

  const productMatch = /^\/api\/products\/(\d+)$/.exec(pathname);
  if (productMatch && method === 'GET') {
    const product = productById(Number(productMatch[1]));
    if (!product || product.status !== 1) return fail(res, 404, '商品不存在或已下架');
    return ok(res, product);
  }

  if (pathname === '/api/products' && method === 'POST') {
    const admin = requireAdmin(req, res);
    if (!admin) return;
    const b = await readJsonBody(req);
    const name = String(b.name || '').trim();
    const categoryId = Number(b.categoryId);
    const price = Number(b.price);
    const stock = Number(b.stock);
    if (!name || !Number.isFinite(categoryId) || !Number.isFinite(price) || price < 0 || !Number.isInteger(stock) || stock < 0) {
      return fail(res, 400, '商品名称、品类、价格与库存参数不合法');
    }
    if (!db.prepare('SELECT id FROM categories WHERE id = ?').get(categoryId)) return fail(res, 400, '品类不存在');
    const info = db.prepare(`INSERT INTO products
      (category_id, name, price, unit, stock, origin, farmer, harvest_date, image_url, description, sales, status, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 1, ?)`)
      .run(categoryId, name, price, String(b.unit || '斤'), stock, String(b.origin || ''), String(b.farmer || ''),
        String(b.harvestDate || ''), String(b.imageUrl || '/uploads/product-01.svg'), String(b.description || ''), new Date().toISOString());
    return ok(res, productById(Number(info.lastInsertRowid)), '商品已新增');
  }

  if (productMatch && method === 'PUT') {
    const admin = requireAdmin(req, res);
    if (!admin) return;
    const id = Number(productMatch[1]);
    const old = db.prepare('SELECT * FROM products WHERE id = ?').get(id);
    if (!old) return fail(res, 404, '商品不存在');
    const b = await readJsonBody(req);
    const price = b.price === undefined ? old.price : Number(b.price);
    const stock = b.stock === undefined ? old.stock : Number(b.stock);
    if (!Number.isFinite(price) || price < 0 || !Number.isInteger(stock) || stock < 0) return fail(res, 400, '价格或库存不合法');
    db.prepare(`UPDATE products SET category_id = ?, name = ?, price = ?, unit = ?, stock = ?,
      origin = ?, farmer = ?, harvest_date = ?, image_url = ?, description = ?, status = ? WHERE id = ?`)
      .run(b.categoryId ?? old.category_id, b.name ?? old.name, price, b.unit ?? old.unit, stock,
        b.origin ?? old.origin, b.farmer ?? old.farmer, b.harvestDate ?? old.harvest_date,
        b.imageUrl ?? old.image_url, b.description ?? old.description, b.status ?? old.status, id);
    return ok(res, productById(id), '商品已更新');
  }

  if (productMatch && method === 'DELETE') {
    const admin = requireAdmin(req, res);
    if (!admin) return;
    const id = Number(productMatch[1]);
    const info = db.prepare('UPDATE products SET status = 0 WHERE id = ?').run(id);
    if (info.changes === 0) return fail(res, 404, '商品不存在');
    return ok(res, { id }, '商品已下架');
  }

  // 购物车
  if (pathname === '/api/cart' && method === 'GET') {
    const user = requireUser(req, res);
    if (!user) return;
    return ok(res, cartList(user.id));
  }

  if (pathname === '/api/cart' && method === 'POST') {
    const user = requireUser(req, res);
    if (!user) return;
    const b = await readJsonBody(req);
    const productId = Number(b.productId);
    const quantity = Number(b.quantity || 1);
    if (!Number.isInteger(productId) || !Number.isInteger(quantity) || quantity <= 0) return fail(res, 400, '商品或数量参数错误');
    const product = db.prepare('SELECT * FROM products WHERE id = ? AND status = 1').get(productId);
    if (!product) return fail(res, 404, '商品不存在或已下架');
    if (quantity > product.stock) return fail(res, 400, `库存不足，当前仅剩 ${product.stock} ${product.unit}`);
    db.prepare(`INSERT INTO cart_items (user_id, product_id, quantity, selected) VALUES (?, ?, ?, 1)
      ON CONFLICT(user_id, product_id) DO UPDATE SET quantity = quantity + excluded.quantity, selected = 1`)
      .run(user.id, productId, quantity);
    const row = db.prepare('SELECT quantity FROM cart_items WHERE user_id = ? AND product_id = ?').get(user.id, productId);
    if (row.quantity > product.stock) {
      db.prepare('UPDATE cart_items SET quantity = ? WHERE user_id = ? AND product_id = ?').run(product.stock, user.id, productId);
      return fail(res, 400, `购物车数量超过库存，已调整至 ${product.stock}`);
    }
    return ok(res, cartList(user.id), '已加入购物车');
  }

  const cartMatch = /^\/api\/cart\/(\d+)$/.exec(pathname);
  if (cartMatch && method === 'PUT') {
    const user = requireUser(req, res);
    if (!user) return;
    const b = await readJsonBody(req);
    const quantity = Number(b.quantity);
    const selected = b.selected === undefined ? undefined : (b.selected ? 1 : 0);
    const item = db.prepare('SELECT ci.*, p.stock FROM cart_items ci JOIN products p ON p.id = ci.product_id WHERE ci.id = ? AND ci.user_id = ?')
      .get(Number(cartMatch[1]), user.id);
    if (!item) return fail(res, 404, '购物车条目不存在');
    if (quantity !== undefined && (!Number.isInteger(quantity) || quantity <= 0 || quantity > item.stock)) {
      return fail(res, 400, `数量需在 1 到 ${item.stock} 之间`);
    }
    db.prepare('UPDATE cart_items SET quantity = ?, selected = ? WHERE id = ?')
      .run(quantity ?? item.quantity, selected ?? item.selected, item.id);
    return ok(res, cartList(user.id), '购物车已更新');
  }

  if (cartMatch && method === 'DELETE') {
    const user = requireUser(req, res);
    if (!user) return;
    db.prepare('DELETE FROM cart_items WHERE id = ? AND user_id = ?').run(Number(cartMatch[1]), user.id);
    return ok(res, cartList(user.id), '已移除');
  }

  if (pathname === '/api/cart' && method === 'DELETE') {
    const user = requireUser(req, res);
    if (!user) return;
    db.prepare('DELETE FROM cart_items WHERE user_id = ?').run(user.id);
    return ok(res, [], '购物车已清空');
  }

  // 订单
  if (pathname === '/api/orders' && method === 'GET') {
    const user = requireUser(req, res);
    if (!user) return;
    let rows;
    if (user.role === 'admin' && url.searchParams.get('all') === '1') {
      rows = db.prepare('SELECT id FROM orders ORDER BY id DESC').all();
    } else {
      rows = db.prepare('SELECT id FROM orders WHERE user_id = ? ORDER BY id DESC').all(user.id);
    }
    return ok(res, rows.map((r) => orderDetail(r.id)));
  }

  const orderMatch = /^\/api\/orders\/(\d+)$/.exec(pathname);
  if (orderMatch && method === 'GET') {
    const user = requireUser(req, res);
    if (!user) return;
    const order = orderDetail(Number(orderMatch[1]));
    if (!order || (order.userId !== user.id && user.role !== 'admin')) return fail(res, 404, '订单不存在');
    return ok(res, order);
  }

  if (pathname === '/api/orders' && method === 'POST') {
    const user = requireUser(req, res);
    if (!user) return;
    const b = await readJsonBody(req);
    const receiver = String(b.receiver || '').trim();
    const phone = String(b.phone || '').trim();
    const address = String(b.address || '').trim();
    const remark = String(b.remark || '').trim();
    const itemIds = Array.isArray(b.itemIds) ? b.itemIds.map(Number) : [];
    if (!receiver || receiver.length > 30) return fail(res, 400, '收货人不能为空且不超过 30 字');
    if (!/^1[3-9]\d{9}$/.test(phone)) return fail(res, 400, '手机号格式不正确');
    if (!address || address.length > 120) return fail(res, 400, '收货地址不能为空且不超过 120 字');
    if (itemIds.length === 0) return fail(res, 400, '请至少勾选一件商品');

    const placeholders = itemIds.map(() => '?').join(',');
    const items = db.prepare(`SELECT ci.id, ci.product_id, ci.quantity, p.name, p.price, p.stock, p.status
      FROM cart_items ci JOIN products p ON p.id = ci.product_id
      WHERE ci.user_id = ? AND ci.selected = 1 AND ci.id IN (${placeholders})`).all(user.id, ...itemIds);
    if (items.length !== itemIds.length) return fail(res, 400, '所选商品与购物车不一致，请刷新后重试');
    for (const it of items) {
      if (it.status !== 1) return fail(res, 400, `商品「${it.name}」已下架`);
      if (it.quantity > it.stock) return fail(res, 400, `商品「${it.name}」库存不足，仅剩 ${it.stock}`);
    }
    const total = Number(items.reduce((sum, it) => sum + it.price * it.quantity, 0).toFixed(2));
    const orderNo = 'AG' + Date.now().toString() + Math.floor(Math.random() * 900 + 100);
    const now = new Date().toISOString();
    try {
      db.exec('BEGIN IMMEDIATE');
      const info = db.prepare('INSERT INTO orders (order_no, user_id, total_amount, receiver, phone, address, remark, status, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)')
        .run(orderNo, user.id, total, receiver, phone, address, remark, '待发货', now);
      const orderId = Number(info.lastInsertRowid);
      const insItem = db.prepare('INSERT INTO order_items (order_id, product_id, product_name, price, quantity, subtotal) VALUES (?, ?, ?, ?, ?, ?)');
      const updStock = db.prepare('UPDATE products SET stock = stock - ?, sales = sales + ? WHERE id = ? AND stock >= ?');
      for (const it of items) {
        insItem.run(orderId, it.product_id, it.name, it.price, it.quantity, Number((it.price * it.quantity).toFixed(2)));
        const r = updStock.run(it.quantity, it.quantity, it.product_id, it.quantity);
        if (r.changes !== 1) throw new Error(`商品「${it.name}」库存不足，下单已回滚`);
      }
      db.prepare(`DELETE FROM cart_items WHERE user_id = ? AND id IN (${placeholders})`).run(user.id, ...itemIds);
      db.exec('COMMIT');
      return ok(res, orderDetail(orderId), '下单成功');
    } catch (e) {
      db.exec('ROLLBACK');
      return fail(res, 400, e.message);
    }
  }

  const statusMatch = /^\/api\/orders\/(\d+)\/status$/.exec(pathname);
  if (statusMatch && method === 'PUT') {
    const admin = requireAdmin(req, res);
    if (!admin) return;
    const allowed = new Set(['待发货', '已发货', '已完成', '已取消']);
    const b = await readJsonBody(req);
    const status = String(b.status || '');
    if (!allowed.has(status)) return fail(res, 400, '订单状态不合法');
    const info = db.prepare('UPDATE orders SET status = ? WHERE id = ?').run(status, Number(statusMatch[1]));
    if (info.changes === 0) return fail(res, 404, '订单不存在');
    return ok(res, orderDetail(Number(statusMatch[1])), '订单状态已更新');
  }

  // 评论与投票
  if (pathname === '/api/comments' && method === 'GET') {
    const productId = url.searchParams.get('productId');
    let rows;
    if (productId && /^\d+$/.test(productId)) {
      rows = db.prepare(`SELECT c.*, u.username, u.avatar_url FROM comments c
        LEFT JOIN users u ON u.id = c.user_id WHERE c.product_id = ? ORDER BY c.id DESC`).all(Number(productId));
    } else {
      rows = db.prepare(`SELECT c.*, u.username, u.avatar_url FROM comments c
        LEFT JOIN users u ON u.id = c.user_id ORDER BY c.id DESC LIMIT 30`).all();
    }
    return ok(res, rows.map((c) => ({
      id: c.id, userId: c.user_id, username: c.username, avatarUrl: c.avatar_url,
      productId: c.product_id, content: c.content, rating: c.rating,
      imageUrl: c.image_url, createdAt: c.created_at
    })));
  }

  if (pathname === '/api/comments' && method === 'POST') {
    const user = requireUser(req, res);
    if (!user) return;
    const b = await readJsonBody(req);
    const content = String(b.content || '').trim();
    const productId = Number(b.productId);
    const rating = Number(b.rating || 5);
    const imageUrl = String(b.imageUrl || '').trim();
    if (!content || content.length > 300) return fail(res, 400, '评论内容不能为空且不超过 300 字');
    if (!Number.isInteger(productId) || !db.prepare('SELECT id FROM products WHERE id = ?').get(productId)) return fail(res, 400, '商品不存在');
    if (!Number.isInteger(rating) || rating < 1 || rating > 5) return fail(res, 400, '评分需为 1-5');
    if (imageUrl && !imageUrl.startsWith('/uploads/')) return fail(res, 400, '图片路径无效');
    const info = db.prepare('INSERT INTO comments (user_id, product_id, content, rating, image_url, created_at) VALUES (?, ?, ?, ?, ?, ?)')
      .run(user.id, productId, content, rating, imageUrl, new Date().toISOString());
    return ok(res, { id: Number(info.lastInsertRowid) }, '评论发表成功');
  }

  const commentMatch = /^\/api\/comments\/(\d+)$/.exec(pathname);
  if (commentMatch && method === 'DELETE') {
    const user = requireUser(req, res);
    if (!user) return;
    const row = db.prepare('SELECT user_id FROM comments WHERE id = ?').get(Number(commentMatch[1]));
    if (!row) return fail(res, 404, '评论不存在');
    if (row.user_id !== user.id && user.role !== 'admin') return fail(res, 403, '只能删除自己的评论');
    db.prepare('DELETE FROM comments WHERE id = ?').run(Number(commentMatch[1]));
    return ok(res, { id: Number(commentMatch[1]) }, '评论已删除');
  }

  if (pathname === '/api/votes' && method === 'GET') {
    const productId = url.searchParams.get('productId');
    const rows = productId && /^\d+$/.test(productId)
      ? db.prepare('SELECT user_id, product_id, vote_type FROM votes WHERE product_id = ?').all(Number(productId))
      : db.prepare('SELECT user_id, product_id, vote_type FROM votes').all();
    return ok(res, rows.map((v) => ({ userId: v.user_id, productId: v.product_id, voteType: v.vote_type })));
  }

  if (pathname === '/api/votes' && method === 'POST') {
    const user = requireUser(req, res);
    if (!user) return;
    const b = await readJsonBody(req);
    const productId = Number(b.productId);
    if (!Number.isInteger(productId) || !db.prepare('SELECT id FROM products WHERE id = ?').get(productId)) return fail(res, 400, '商品不存在');
    const exists = db.prepare('SELECT id FROM votes WHERE user_id = ? AND product_id = ?').get(user.id, productId);
    let voted;
    if (exists) {
      db.prepare('DELETE FROM votes WHERE id = ?').run(exists.id);
      voted = false;
    } else {
      db.prepare('INSERT INTO votes (user_id, product_id, vote_type, created_at) VALUES (?, ?, ?, ?)')
        .run(user.id, productId, String(b.voteType || 'like'), new Date().toISOString());
      voted = true;
    }
    const count = Number(db.prepare('SELECT COUNT(*) AS c FROM votes WHERE product_id = ?').get(productId).c);
    return ok(res, { voted, voteCount: count }, voted ? '已点赞' : '已取消点赞');
  }

  // 图片上传
  if (pathname === '/api/upload' && method === 'POST') {
    const user = requireUser(req, res);
    if (!user) return;
    const contentType = req.headers['content-type'] || '';
    if (!contentType.startsWith('multipart/form-data')) return fail(res, 400, '请使用 multipart/form-data 上传');
    const { files } = await parseMultipart(req, contentType);
    if (!files || files.length === 0) return fail(res, 400, '未收到图片文件');
    const urlPath = saveUploadedFile(files[0], user.id);
    return ok(res, { url: urlPath, downloadUrl: `/api/files/${urlPath.split('/').pop()}?download=1`, size: files[0].content.length }, '上传成功');
  }

  // 后台统计
  if (pathname === '/api/admin/stats' && method === 'GET') {
    const admin = requireAdmin(req, res);
    if (!admin) return;
    return ok(res, {
      stats: agent.queryStats(),
      orders: agent.queryOrders('全部').slice(0, 5),
      categories: db.prepare('SELECT c.id, c.name, COUNT(p.id) AS product_count FROM categories c LEFT JOIN products p ON p.category_id = c.id AND p.status = 1 GROUP BY c.id').all()
        .map((c) => ({ id: c.id, name: c.name, productCount: c.product_count }))
    });
  }

  // 智能体对话
  if (pathname === '/api/agent/chat' && method === 'POST') {
    const b = await readJsonBody(req);
    const result = await agent.chat(b.message, b.mode === 'kb' ? 'kb' : 'llm', b.history);
    return ok(res, result);
  }

  return fail(res, 404, `接口不存在: ${method} ${pathname}`);
}

const server = http.createServer((req, res) => {
  handle(req, res).catch((err) => {
    console.error('[server error]', req.method, req.url, err);
    if (!res.headersSent) fail(res, 500, err.message || '服务器内部错误');
  });
});

if (require.main === module) {
  server.listen(PORT, HOST, () => {
    console.log(`助农果蔬直采平台后端已启动: http://127.0.0.1:${PORT}`);
    console.log(`健康检查: http://127.0.0.1:${PORT}/api/health`);
    console.log(`演示账号: user/user123（普通用户）, admin/admin123（管理员）`);
  });
}

module.exports = { server, handle };
