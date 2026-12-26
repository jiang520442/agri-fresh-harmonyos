'use strict';

const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { UPLOAD_DIR } = require('./db');

// 课程演示用固定签名密钥；生产部署请通过环境变量 AGRI_TOKEN_SECRET 覆盖。
const TOKEN_SECRET = process.env.AGRI_TOKEN_SECRET || 'agri-course-demo-secret-2026';
const MAX_BODY = 12 * 1024 * 1024;
const ALLOWED_MIME = new Set(['image/png', 'image/jpeg', 'image/jpg', 'image/webp', 'image/svg+xml']);
const MIME_EXT = {
  'image/png': '.png',
  'image/jpeg': '.jpg',
  'image/jpg': '.jpg',
  'image/webp': '.webp',
  'image/svg+xml': '.svg'
};

function sendJson(res, status, data) {
  const body = Buffer.from(JSON.stringify(data), 'utf8');
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': body.length,
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Cache-Control': 'no-store'
  });
  res.end(body);
}

function readRawBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY) {
        reject(new Error('请求体过大，限制为 12MB'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

async function readJsonBody(req) {
  const raw = await readRawBody(req);
  if (raw.length === 0) return {};
  try {
    return JSON.parse(raw.toString('utf8'));
  } catch (e) {
    throw new Error('JSON 格式错误');
  }
}

// 解析 multipart/form-data，支持文本字段与二进制文件
async function parseMultipart(req, contentType) {
  const match = /boundary=(?:"([^"]+)"|([^;]+))/i.exec(contentType || '');
  if (!match) throw new Error('缺少 multipart boundary');
  const boundary = `--${(match[1] || match[2]).trim()}`;
  const raw = await readRawBody(req);
  const boundaryBuf = Buffer.from(boundary, 'utf8');
  const fields = {};
  const files = [];
  let pos = raw.indexOf(boundaryBuf);
  while (pos !== -1) {
    const start = pos + boundaryBuf.length;
    if (raw.slice(start, start + 2).toString('utf8') === '--') break;
    const next = raw.indexOf(boundaryBuf, start);
    if (next === -1) break;
    let part = raw.slice(start + 2, next - 2); // 跳过开头与结尾的 CRLF
    const sep = part.indexOf('\r\n\r\n');
    if (sep === -1) {
      pos = next;
      continue;
    }
    const headerText = part.slice(0, sep).toString('utf8');
    const content = part.slice(sep + 4);
    const nameMatch = /name="([^"]+)"/i.exec(headerText);
    const fileMatch = /filename="([^"]+)"/i.exec(headerText);
    const mimeMatch = /Content-Type:\s*([^\r\n]+)/i.exec(headerText);
    if (nameMatch) {
      if (fileMatch) {
        const mime = (mimeMatch ? mimeMatch[1].trim() : 'application/octet-stream').toLowerCase();
        files.push({
          field: nameMatch[1],
          originalName: fileMatch[1],
          mime,
          content
        });
      } else {
        fields[nameMatch[1]] = content.toString('utf8');
      }
    }
    pos = next;
  }
  return { fields, files };
}

function saveUploadedFile(file, ownerId) {
  if (!ALLOWED_MIME.has(file.mime)) {
    throw new Error('仅支持 PNG/JPG/WEBP/SVG 图片格式');
  }
  if (file.content.length > 10 * 1024 * 1024) {
    throw new Error('单张图片不能超过 10MB');
  }
  const ext = MIME_EXT[file.mime];
  const filename = `${Date.now()}-${crypto.randomBytes(6).toString('hex')}${ext}`;
  fs.writeFileSync(path.join(UPLOAD_DIR, filename), file.content);
  dbInsertFile(ownerId, filename, file.mime, file.content.length);
  return `/uploads/${filename}`;
}

function dbInsertFile(ownerId, filename, mime, size) {
  const { db } = require('./db');
  db.prepare('INSERT INTO upload_files (owner_id, filename, biz_type, mime_type, size, created_at) VALUES (?, ?, ?, ?, ?, ?)')
    .run(ownerId || null, filename, 'image', mime, size, new Date().toISOString());
}

function serveUpload(res, filename, download = false) {
  const safe = path.basename(String(filename || ''));
  if (!safe || safe !== filename || !/^[A-Za-z0-9._-]+$/.test(safe)) {
    sendJson(res, 400, { code: 400, message: '非法文件名' });
    return;
  }
  const filePath = path.join(UPLOAD_DIR, safe);
  if (!fs.existsSync(filePath)) {
    sendJson(res, 404, { code: 404, message: '文件不存在' });
    return;
  }
  const ext = path.extname(safe).toLowerCase();
  const mime = { '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp' }[ext] || 'application/octet-stream';
  const data = fs.readFileSync(filePath);
  const headers = {
    'Content-Type': mime,
    'Content-Length': data.length,
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'public, max-age=3600'
  };
  if (download) headers['Content-Disposition'] = `attachment; filename="${safe}"`;
  res.writeHead(200, headers);
  res.end(data);
}

function createToken(user) {
  const payload = Buffer.from(JSON.stringify({
    uid: user.id,
    role: user.role,
    exp: Date.now() + 7 * 24 * 3600 * 1000
  }), 'utf8').toString('base64url');
  const sig = crypto.createHmac('sha256', TOKEN_SECRET).update(payload).digest('base64url');
  return `${payload}.${sig}`;
}

function verifyToken(token) {
  if (!token) return null;
  const parts = String(token).split('.');
  if (parts.length !== 2) return null;
  const expected = crypto.createHmac('sha256', TOKEN_SECRET).update(parts[0]).digest('base64url');
  const a = Buffer.from(parts[1]);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return null;
  try {
    const payload = JSON.parse(Buffer.from(parts[0], 'base64url').toString('utf8'));
    if (payload.exp < Date.now()) return null;
    return payload;
  } catch (e) {
    return null;
  }
}

function parseUrl(req) {
  return new URL(req.url, `http://${req.headers.host || 'localhost'}`);
}

function getAuthUser(req, db) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  const payload = verifyToken(token);
  if (!payload) return null;
  return db.prepare('SELECT id, username, avatar_url, phone, role, created_at FROM users WHERE id = ?').get(payload.uid) || null;
}

module.exports = {
  sendJson, readRawBody, readJsonBody, parseMultipart,
  saveUploadedFile, serveUpload, createToken, verifyToken,
  parseUrl, getAuthUser
};
