'use strict';

const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { DatabaseSync } = require('node:sqlite');

const DATA_DIR = path.join(__dirname, '..', 'data');
const UPLOAD_DIR = path.join(DATA_DIR, 'uploads');
const ASSETS_DIR = path.join(__dirname, '..', 'assets', 'photos');
const DB_PATH = path.join(DATA_DIR, 'agri.db');

fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const db = new DatabaseSync(DB_PATH);
db.exec('PRAGMA foreign_keys = ON;');

function hashPassword(password, salt = crypto.randomBytes(16).toString('hex')) {
  const hash = crypto.scryptSync(password, salt, 32).toString('hex');
  return `${salt}:${hash}`;
}

function verifyPassword(password, stored) {
  const parts = String(stored || '').split(':');
  if (parts.length !== 2) return false;
  const hash = crypto.scryptSync(password, parts[0], 32).toString('hex');
  return crypto.timingSafeEqual(Buffer.from(hash, 'hex'), Buffer.from(parts[1], 'hex'));
}

function createSchema() {
  db.exec(`
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      avatar_url TEXT NOT NULL DEFAULT '',
      phone TEXT NOT NULL DEFAULT '',
      role TEXT NOT NULL DEFAULT 'user',
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS categories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      icon TEXT NOT NULL DEFAULT '',
      sort_order INTEGER NOT NULL DEFAULT 0
    );

    CREATE TABLE IF NOT EXISTS banners (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      subtitle TEXT NOT NULL DEFAULT '',
      image_url TEXT NOT NULL,
      link_product_id INTEGER,
      sort_order INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (link_product_id) REFERENCES products(id) ON DELETE SET NULL
    );

    CREATE TABLE IF NOT EXISTS products (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      category_id INTEGER NOT NULL,
      name TEXT NOT NULL,
      price REAL NOT NULL CHECK(price >= 0),
      unit TEXT NOT NULL DEFAULT '斤',
      stock INTEGER NOT NULL CHECK(stock >= 0),
      origin TEXT NOT NULL DEFAULT '',
      farmer TEXT NOT NULL DEFAULT '',
      harvest_date TEXT NOT NULL DEFAULT '',
      image_url TEXT NOT NULL DEFAULT '',
      description TEXT NOT NULL DEFAULT '',
      sales INTEGER NOT NULL DEFAULT 0,
      status INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories(id)
    );

    CREATE TABLE IF NOT EXISTS cart_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      quantity INTEGER NOT NULL CHECK(quantity > 0),
      selected INTEGER NOT NULL DEFAULT 1,
      UNIQUE(user_id, product_id),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS orders (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_no TEXT NOT NULL UNIQUE,
      user_id INTEGER NOT NULL,
      total_amount REAL NOT NULL,
      receiver TEXT NOT NULL,
      phone TEXT NOT NULL,
      address TEXT NOT NULL,
      remark TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT '待发货',
      created_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id)
    );

    CREATE TABLE IF NOT EXISTS order_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      product_name TEXT NOT NULL,
      price REAL NOT NULL,
      quantity INTEGER NOT NULL,
      subtotal REAL NOT NULL,
      FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id)
    );

    CREATE TABLE IF NOT EXISTS comments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      content TEXT NOT NULL,
      rating INTEGER NOT NULL DEFAULT 5,
      image_url TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS votes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      vote_type TEXT NOT NULL DEFAULT 'like',
      created_at TEXT NOT NULL,
      UNIQUE(user_id, product_id),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS upload_files (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      owner_id INTEGER,
      filename TEXT NOT NULL UNIQUE,
      biz_type TEXT NOT NULL DEFAULT 'image',
      mime_type TEXT NOT NULL DEFAULT 'image/png',
      size INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id);
    CREATE INDEX IF NOT EXISTS idx_orders_user ON orders(user_id);
    CREATE INDEX IF NOT EXISTS idx_comments_product ON comments(product_id);
  `);
}

const ARTICLES = [
  { name: '红富士苹果', color: '#D94F4F', accent: '#F2B8A2', shape: 'circle' },
  { name: '赣南脐橙', color: '#E88A2C', accent: '#F8D49C', shape: 'circle' },
  { name: '阳光玫瑰葡萄', color: '#7BAE4F', accent: '#D5E8B5', shape: 'cluster' },
  { name: '丹东草莓', color: '#D93B57', accent: '#F4A9B8', shape: 'berry' },
  { name: '有机番茄', color: '#D6453D', accent: '#F2A69E', shape: 'circle' },
  { name: '高山黄瓜', color: '#4B9B4F', accent: '#A8D6A6', shape: 'strip' },
  { name: '娃娃菜', color: '#8CBF62', accent: '#E4F0C8', shape: 'leaf' },
  { name: '紫皮洋葱', color: '#8C5BA8', accent: '#D8BEE8', shape: 'circle' },
  { name: '农家土鸡蛋', color: '#D8B27A', accent: '#F5E2C4', shape: 'oval' },
  { name: '五常稻花香米', color: '#C9A86A', accent: '#F0E2C2', shape: 'bag' },
  { name: '土蜂蜜', color: '#D99A25', accent: '#F6DA9E', shape: 'jar' },
  { name: '鲜切果盘', color: '#E27A9B', accent: '#F7C8D7', shape: 'box' }
];

function makeIllustration(filename, title, subtitle, color, accent, shape) {
  const filePath = path.join(UPLOAD_DIR, filename);
  if (fs.existsSync(filePath)) return `/uploads/${filename}`;
  let artwork = '';
  if (shape === 'cluster') {
    artwork = `<g fill="${color}" opacity="0.9"><circle cx="270" cy="150" r="26"/><circle cx="315" cy="150" r="26"/><circle cx="360" cy="150" r="26"/><circle cx="292" cy="190" r="26"/><circle cx="338" cy="190" r="26"/><circle cx="315" cy="230" r="26"/></g>`;
  } else if (shape === 'strip') {
    artwork = `<rect x="280" y="95" width="70" height="180" rx="35" fill="${color}"/><rect x="300" y="110" width="12" height="150" rx="6" fill="${accent}" opacity="0.6"/>`;
  } else if (shape === 'leaf') {
    artwork = `<path d="M315 95 C390 130 390 230 315 275 C240 230 240 130 315 95 Z" fill="${color}"/><path d="M315 110 L315 260" stroke="${accent}" stroke-width="8" stroke-linecap="round"/>`;
  } else if (shape === 'berry') {
    artwork = `<path d="M315 110 C365 145 355 240 315 270 C275 240 265 145 315 110 Z" fill="${color}"/><path d="M290 115 L315 95 L340 115" fill="none" stroke="#4B9B4F" stroke-width="10" stroke-linecap="round"/>`;
  } else if (shape === 'oval') {
    artwork = `<ellipse cx="315" cy="185" rx="62" ry="82" fill="${color}"/><ellipse cx="297" cy="160" rx="16" ry="24" fill="${accent}" opacity="0.55"/>`;
  } else if (shape === 'bag') {
    artwork = `<rect x="255" y="105" width="120" height="165" rx="14" fill="${color}"/><rect x="275" y="135" width="80" height="60" rx="8" fill="${accent}"/>`;
  } else if (shape === 'jar') {
    artwork = `<rect x="265" y="120" width="100" height="150" rx="18" fill="${color}"/><rect x="280" y="95" width="70" height="30" rx="6" fill="${accent}"/>`;
  } else if (shape === 'box') {
    artwork = `<rect x="245" y="135" width="140" height="110" rx="16" fill="${color}"/><circle cx="285" cy="175" r="22" fill="${accent}"/><circle cx="340" cy="185" r="22" fill="${accent}"/>`;
  } else {
    artwork = `<circle cx="315" cy="185" r="78" fill="${color}"/><circle cx="290" cy="160" r="22" fill="${accent}" opacity="0.55"/>`;
  }
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="630" height="380" viewBox="0 0 630 380">
  <rect width="630" height="380" fill="#F6F8F3"/>
  <circle cx="315" cy="185" r="122" fill="${accent}" opacity="0.35"/>
  ${artwork}
  <text x="315" y="330" text-anchor="middle" font-family="sans-serif" font-size="26" font-weight="600" fill="#26352B">${title}</text>
  <text x="315" y="358" text-anchor="middle" font-family="sans-serif" font-size="16" fill="#6B7A70">${subtitle}</text>
</svg>`;
  fs.writeFileSync(filePath, svg, 'utf8');
  return `/uploads/${filename}`;
}

function seedData() {
  const userCount = db.prepare('SELECT COUNT(*) AS c FROM users').get().c;
  if (userCount > 0) return;

  const now = new Date().toISOString();
  const insertUser = db.prepare('INSERT INTO users (username, password_hash, avatar_url, phone, role, created_at) VALUES (?, ?, ?, ?, ?, ?)');
  insertUser.run('admin', hashPassword('admin123'), '', '13800000000', 'admin', now);
  insertUser.run('user', hashPassword('user123'), '', '13900000000', 'user', now);
  insertUser.run('lisi', hashPassword('lisi123'), '', '13700000000', 'user', now);

  const categories = [
    ['时令水果', 'fruit', 1],
    ['新鲜蔬菜', 'vegetable', 2],
    ['根茎菌菇', 'root', 3],
    ['农家特产', 'special', 4],
    ['优选粮油', 'grain', 5],
    ['鲜切净菜', 'freshcut', 6]
  ];
  const insCat = db.prepare('INSERT INTO categories (name, icon, sort_order) VALUES (?, ?, ?)');
  for (const c of categories) insCat.run(...c);

  const products = [
    [1, '红富士苹果', 12.8, '斤', 320, '陕西洛川', '张建国', '2026-10-28', '果形端正、脆甜多汁，洛川塬上生态种植，农户现摘直发。', 186],
    [1, '赣南脐橙', 9.9, '斤', 260, '江西赣州', '刘春华', '2026-11-12', '日照充足，酸甜适口，果肉细嫩无渣，富含维生素C。', 142],
    [1, '阳光玫瑰葡萄', 26.8, '斤', 120, '云南宾川', '李文军', '2026-11-20', '玫瑰香气浓郁，糖度高，颗粒饱满，冷链直达。', 98],
    [1, '丹东草莓', 32.0, '斤', 90, '辽宁丹东', '王秀兰', '2026-12-18', '红颜品种，奶油香气，自然成熟，不使用催熟剂。', 210],
    [2, '有机番茄', 7.5, '斤', 400, '山东寿光', '赵明远', '2026-12-20', '沙瓤多汁，有机认证温室种植，适合生食与烹饪。', 175],
    [2, '高山黄瓜', 5.8, '斤', 380, '湖北恩施', '陈大勇', '2026-12-21', '海拔800米高山种植，脆嫩清香，带花采摘。', 133],
    [2, '娃娃菜', 4.5, '斤', 450, '云南昆明', '杨丽萍', '2026-12-22', '叶片鲜嫩，清甜爽口，适合上汤与清炒。', 88],
    [3, '紫皮洋葱', 6.2, '斤', 300, '甘肃酒泉', '马志强', '2026-11-05', '紫皮辛辣适中，耐储存，产地直供。', 64],
    [4, '农家土鸡蛋', 28.0, '盒', 150, '河南信阳', '周桂英', '2026-12-15', '林下散养，30枚/盒，蛋黄色泽自然，蛋黄紧实。', 156],
    [4, '土蜂蜜', 58.0, '瓶', 80, '广西巴马', '韦志成', '2026-10-10', '中华蜜蜂酿造，500g/瓶，自然结晶，无添加。', 73],
    [5, '五常稻花香米', 49.9, '袋', 200, '黑龙江五常', '孙立国', '2026-11-01', '当季新米，5kg/袋，米粒莹润，饭香浓郁。', 119],
    [6, '鲜切果盘', 19.9, '份', 100, '中央前置仓', '产地直采组装', '2026-12-24', '当日现切，含时令水果四种，冷链配送到家。', 91]
  ];

  const insProd = db.prepare(`INSERT INTO products
    (category_id, name, price, unit, stock, origin, farmer, harvest_date, image_url, description, sales, status, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)`);
  products.forEach((p, index) => {
    const img = `/uploads/product-${String(index + 1).padStart(2, '0')}.jpg`;
    insProd.run(p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7], img, p[8], p[9], now);
  });

  const bannerData = [
    ['产地直采 · 新鲜到家', '农户现摘，48小时直达', '/uploads/banner-01.jpg', 1, 1],
    ['冬季时令水果上新', '丹东草莓 / 赣南脐橙限时特惠', '/uploads/banner-02.jpg', 4, 2],
    ['溯源可见 · 每一份安心', '查看产地、农户与采摘日期', '/uploads/banner-03.jpg', 9, 3]
  ];
  bannerData.forEach((b) => {
    db.prepare('INSERT INTO banners (title, subtitle, image_url, link_product_id, sort_order) VALUES (?, ?, ?, ?, ?)').run(b[0], b[1], b[2], b[3], b[4]);
  });

  makeIllustration('avatar-default.svg', '果蔬用户', '助农直采会员', '#4B9B6E', '#D7EBDD', 'circle');
  makeIllustration('avatar-admin.svg', '产地管理员', '平台运营后台', '#4C6FA8', '#D9E4F5', 'bag');

  const insComment = db.prepare('INSERT INTO comments (user_id, product_id, content, rating, image_url, created_at) VALUES (?, ?, ?, ?, ?, ?)');
  insComment.run(2, 1, '苹果很脆很甜，箱子里还放了产地卡片，孩子很喜欢。', 5, '/uploads/product-01.jpg', now);
  insComment.run(3, 4, '草莓新鲜，没有压坏，快递第二天就到了。', 5, '/uploads/product-04.jpg', now);
  insComment.run(2, 5, '番茄沙瓤，炒蛋特别香，会回购。', 4, '', now);
  insComment.run(3, 9, '土鸡蛋个头均匀，蛋黄颜色很好。', 5, '', now);

  const insVote = db.prepare('INSERT INTO votes (user_id, product_id, vote_type, created_at) VALUES (?, ?, ?, ?)');
  insVote.run(2, 1, 'like', now);
  insVote.run(2, 4, 'like', now);
  insVote.run(3, 1, 'like', now);

  const orderNo = 'AG' + Date.now() + '001';
  const orderInfo = db.prepare('INSERT INTO orders (order_no, user_id, total_amount, receiver, phone, address, remark, status, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)')
    .run(orderNo, 2, 45.6, '李同学', '13900000000', '南宁市西乡塘区大学路100号', '请放门卫', '已完成', now);
  const oid = Number(orderInfo.lastInsertRowid);
  const insItem = db.prepare('INSERT INTO order_items (order_id, product_id, product_name, price, quantity, subtotal) VALUES (?, ?, ?, ?, ?, ?)');
  insItem.run(oid, 1, '红富士苹果', 12.8, 2, 25.6);
  insItem.run(oid, 5, '有机番茄', 7.5, 2, 15.0);
  insItem.run(oid, 6, '高山黄瓜', 5.8, 1, 5.8);
  db.prepare('INSERT INTO cart_items (user_id, product_id, quantity, selected) VALUES (?, ?, ?, 1)').run(2, 4, 2);
}

// 将随源码交付的实物照片同步到可访问目录，并把旧版插画路径升级为实物图
function syncRealPhotos() {
  if (!fs.existsSync(ASSETS_DIR)) return;
  for (const name of fs.readdirSync(ASSETS_DIR)) {
    if (!/\.jpe?g$/i.test(name)) continue;
    const src = path.join(ASSETS_DIR, name);
    const dst = path.join(UPLOAD_DIR, name);
    if (!fs.existsSync(dst) || fs.statSync(src).size !== fs.statSync(dst).size) {
      fs.copyFileSync(src, dst);
    }
  }
  const upgrade = (url) => String(url || '').replace(/^\/uploads\/(product-\d{2}|banner-\d{2})\.svg$/, '/uploads/$1.jpg');
  for (const table of ['products', 'banners', 'comments']) {
    const rows = db.prepare(`SELECT id, image_url FROM ${table}`).all();
    const upd = db.prepare(`UPDATE ${table} SET image_url = ? WHERE id = ?`);
    for (const row of rows) {
      const next = upgrade(row.image_url);
      if (next !== row.image_url) upd.run(next, row.id);
    }
  }
}

createSchema();
seedData();
syncRealPhotos();

module.exports = { db, DATA_DIR, UPLOAD_DIR, ASSETS_DIR, DB_PATH, hashPassword, verifyPassword };
