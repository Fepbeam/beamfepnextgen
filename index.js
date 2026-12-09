'use strict';

// Solomon single-server backend: Node.js HTTP + built-in SQLite + Server-Sent Events.
// No third-party npm packages are required. Use Node.js 22.13+ (node:sqlite available without a startup flag).
const http = require('node:http');
const path = require('node:path');
const fs = require('node:fs');
const crypto = require('node:crypto');
const { promisify } = require('node:util');
const { DatabaseSync } = require('node:sqlite');
const scrypt = promisify(crypto.scrypt);

const ROOT = __dirname;
const PUBLIC_DIR = __dirname;
const DATA_DIR = process.env.DATA_DIR || path.join(__dirname, 'data');
fs.mkdirSync(DATA_DIR, { recursive: true });
const DB_FILE = process.env.DATABASE_FILE || path.join(DATA_DIR, 'solomon.sqlite');
const PORT = Number(process.env.PORT || 3000);
const SESSION_DAYS = 30;
const CORS_ORIGINS = new Set(String(process.env.CORS_ORIGINS || '').split(',').map(value => value.trim()).filter(Boolean));
const COOKIE_SAMESITE = String(process.env.COOKIE_SAMESITE || 'Lax');
const db = new DatabaseSync(DB_FILE);
db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;');
db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    display_name TEXT NOT NULL,
    password_salt TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    total_stars INTEGER NOT NULL DEFAULT 0,
    current_streak INTEGER NOT NULL DEFAULT 0,
    best_streak INTEGER NOT NULL DEFAULT 0,
    total_games INTEGER NOT NULL DEFAULT 0,
    total_correct INTEGER NOT NULL DEFAULT 0,
    total_questions INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS score_events (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    stars INTEGER NOT NULL,
    level TEXT NOT NULL,
    subject TEXT NOT NULL,
    difficulty TEXT NOT NULL,
    correct INTEGER NOT NULL,
    total INTEGER NOT NULL,
    created_at INTEGER NOT NULL
  );
  CREATE INDEX IF NOT EXISTS idx_score_events_created ON score_events(created_at);
  CREATE INDEX IF NOT EXISTS idx_score_events_user ON score_events(user_id);
`);

const questions = JSON.parse(fs.readFileSync(path.join(__dirname, 'questions.json'), 'utf8'));
const activeRounds = new Map();
const liveClients = new Set();
const rateBuckets = new Map();
const MIME = {
  '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8', '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.ico': 'image/x-icon'
};

function json(res, status, payload, extraHeaders = {}) {
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
    'Cache-Control': 'no-store',
    ...extraHeaders
  });
  res.end(body);
}
function parseCookies(header = '') {
  const out = {};
  for (const part of header.split(';')) {
    const index = part.indexOf('=');
    if (index < 0) continue;
    const key = part.slice(0, index).trim();
    const value = part.slice(index + 1).trim();
    try { out[key] = decodeURIComponent(value); } catch { out[key] = value; }
  }
  return out;
}
function hashToken(token) { return crypto.createHash('sha256').update(token).digest('hex'); }
function setSessionCookie(req, res, userId) {
  const token = crypto.randomBytes(32).toString('base64url');
  const expiresAt = Date.now() + SESSION_DAYS * 24 * 60 * 60 * 1000;
  db.prepare('INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,?,?)').run(hashToken(token), userId, expiresAt);
  const secure = COOKIE_SAMESITE.toLowerCase() === 'none' || process.env.COOKIE_SECURE === 'true' || req.headers['x-forwarded-proto'] === 'https' || process.env.NODE_ENV === 'production';
  res.setHeader('Set-Cookie', `solomon_sid=${encodeURIComponent(token)}; Path=/; HttpOnly; SameSite=${COOKIE_SAMESITE}; Max-Age=${SESSION_DAYS * 86400}${secure ? '; Secure' : ''}`);
}
function clearSessionCookie(res) {
  const secure = COOKIE_SAMESITE.toLowerCase() === 'none' || process.env.COOKIE_SECURE === 'true' || process.env.NODE_ENV === 'production';
  res.setHeader('Set-Cookie', `solomon_sid=; Path=/; HttpOnly; SameSite=${COOKIE_SAMESITE}; Max-Age=0${secure ? '; Secure' : ''}`);
}
function applyCors(req, res) {
  const origin = req.headers.origin;
  if (!origin) return true;

  // Same-origin requests (for example the full app hosted on Render) do not
  // need CORS headers and should work even when CORS_ORIGINS only lists Pages.
  try {
    const parsedOrigin = new URL(origin);
    const requestHost = String(req.headers['x-forwarded-host'] || req.headers.host || '').split(',')[0].trim();
    const forwardedProto = String(req.headers['x-forwarded-proto'] || (process.env.NODE_ENV === 'production' ? 'https' : 'http')).split(',')[0].trim();
    if (requestHost && parsedOrigin.host.toLowerCase() === requestHost.toLowerCase() && parsedOrigin.protocol === `${forwardedProto}:`) return true;
  } catch {}

  if (!CORS_ORIGINS.has(origin)) return false;
  res.setHeader('Access-Control-Allow-Origin', origin);
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  res.setHeader('Access-Control-Max-Age', '600');
  res.setHeader('Vary', 'Origin');
  return true;
}
function getUserByToken(token) {
  if (!token) return null;
  const row = db.prepare(`SELECT u.id,u.email,u.display_name,u.total_stars,u.current_streak,u.best_streak,
    u.total_games,u.total_correct,u.total_questions,s.expires_at
    FROM sessions s JOIN users u ON u.id=s.user_id WHERE s.token_hash=?`).get(hashToken(token));
  if (!row) return null;
  if (row.expires_at < Date.now()) {
    db.prepare('DELETE FROM sessions WHERE token_hash=?').run(hashToken(token));
    return null;
  }
  return row;
}
function bearerToken(req) {
  const header = String(req.headers.authorization || '');
  const match = header.match(/^Bearer\s+([A-Za-z0-9_-]{32,})$/i);
  return match ? match[1] : null;
}
function requestUser(req) {
  // Bearer tokens work across GitHub Pages and an independently hosted API.
  // Cookie parsing remains as a backwards-compatible fallback for same-origin installs.
  return getUserByToken(bearerToken(req) || parseCookies(req.headers.cookie).solomon_sid);
}
function createSessionToken(userId) {
  const token = crypto.randomBytes(32).toString('base64url');
  const expiresAt = Date.now() + SESSION_DAYS * 24 * 60 * 60 * 1000;
  db.prepare('INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,?,?)').run(hashToken(token), userId, expiresAt);
  return token;
}
function safeUser(row) {
  return {
    id: row.id, email: row.email, name: row.display_name,
    stats: {
      stars: row.total_stars, currentStreak: row.current_streak, bestStreak: row.best_streak,
      games: row.total_games, totalCorrect: row.total_correct, totalQuestions: row.total_questions
    }
  };
}
function rateAllowed(req, scope, max = 15, windowMs = 60_000) {
  const forwarded = process.env.TRUST_PROXY === 'true' ? String(req.headers['x-forwarded-for'] || '').split(',')[0].trim() : '';
  const clientIp = forwarded || req.socket.remoteAddress || 'unknown';
  const key = `${clientIp}:${scope}`;
  const now = Date.now();
  let bucket = rateBuckets.get(key);
  if (!bucket || bucket.resetAt <= now) bucket = { count: 0, resetAt: now + windowMs };
  bucket.count += 1;
  rateBuckets.set(key, bucket);
  return bucket.count <= max;
}
async function readJson(req) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 32 * 1024) throw Object.assign(new Error('ข้อมูลมีขนาดใหญ่เกินไป'), { status: 413 });
    chunks.push(chunk);
  }
  if (!size) return {};
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8')); }
  catch { throw Object.assign(new Error('รูปแบบ JSON ไม่ถูกต้อง'), { status: 400 }); }
}
function validLevel(v) { return ['primary', 'secondary', 'university'].includes(v); }
function validSubject(v) { return ['all', 'math', 'science', 'english', 'thai', 'social', 'iq'].includes(v); }
function validDifficulty(v) { return ['all', 'easy', 'medium', 'hard'].includes(v); }
function pickQuestions(pool, count) {
  const list = [...pool];
  for (let i = list.length - 1; i > 0; i--) {
    const j = crypto.randomInt(i + 1);
    [list[i], list[j]] = [list[j], list[i]];
  }
  return list.slice(0, Math.min(count, list.length));
}
function publicQuestion(q) { return { id: q.id, q: q.q, opts: q.opts, subject: q.subject, difficulty: q.difficulty }; }
function computeLeaderboard(period, currentUserId = null) {
  let rows;
  if (period === 'weekly') {
    const since = Date.now() - 7 * 24 * 60 * 60 * 1000;
    rows = db.prepare(`SELECT u.id,u.display_name,COALESCE(SUM(e.stars),0) AS points,
      u.total_stars,u.total_games,u.best_streak,u.created_at
      FROM users u LEFT JOIN score_events e ON e.user_id=u.id AND e.created_at>=?
      GROUP BY u.id ORDER BY points DESC,u.created_at ASC`).all(since);
  } else {
    rows = db.prepare(`SELECT id,display_name,total_stars AS points,total_stars,total_games,best_streak,created_at
      FROM users ORDER BY total_stars DESC,created_at ASC`).all();
  }
  const ranked = rows.map((row, index) => ({
    rank: index + 1, id: row.id, name: row.display_name,
    points: Number(row.points), stars: Number(row.total_stars),
    games: Number(row.total_games), bestStreak: Number(row.best_streak),
    isMe: row.id === currentUserId
  }));
  return {
    period, updatedAt: new Date().toISOString(),
    entries: ranked.filter(row => row.points > 0).slice(0, 20),
    me: ranked.find(row => row.id === currentUserId) || null,
    totalPlayers: ranked.filter(row => row.points > 0).length
  };
}
function broadcastLeaderboard() {
  const message = `event: leaderboard:update\ndata: ${JSON.stringify({ updatedAt: new Date().toISOString() })}\n\n`;
  for (const client of [...liveClients]) {
    try { client.write(message); } catch { liveClients.delete(client); }
  }
}
function serveStatic(urlPath, res) {
  let relative;
  try { relative = decodeURIComponent(urlPath); } catch { relative = '/'; }
  if (relative === '/') relative = '/index.html';
  const target = path.resolve(PUBLIC_DIR, `.${relative}`);
  const rel = path.relative(PUBLIC_DIR, target);
  if (rel.startsWith('..') || path.isAbsolute(rel)) return json(res, 403, { error: 'ไม่อนุญาตให้เข้าถึงไฟล์นี้' });
  let file = target;
  if (!fs.existsSync(file) || !fs.statSync(file).isFile()) file = path.join(PUBLIC_DIR, 'index.html');
  try {
    const body = fs.readFileSync(file);
    res.writeHead(200, {
      'Content-Type': MIME[path.extname(file).toLowerCase()] || 'application/octet-stream',
      'Content-Length': body.length,
      'Cache-Control': ['.html','.css','.js','.json'].includes(path.extname(file).toLowerCase()) ? 'no-cache' : 'public, max-age=3600'
    });
    res.end(body);
  } catch { json(res, 404, { error: 'ไม่พบไฟล์' }); }
}

async function handleApi(req, res, url) {
  const method = req.method;
  const pathname = url.pathname.length > 1 ? url.pathname.replace(/\/+$/, '') : url.pathname;

  if (method === 'GET' && pathname === '/api/health') {
    return json(res, 200, { ok: true, service: 'Solomon', version: '4.5.0', auth: 'bearer-token', database: db.prepare('SELECT 1 AS ok').get()?.ok === 1 ? 'connected' : 'error', questionCount: questions.length, time: new Date().toISOString() });
  }
  if (method === 'GET' && pathname === '/api/leaderboard/stream') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache, no-transform',
      'Connection': 'keep-alive',
      'X-Accel-Buffering': 'no'
    });
    res.write(`retry: 3000\nevent: connected\ndata: ${JSON.stringify({ at: new Date().toISOString() })}\n\n`);
    liveClients.add(res);
    req.on('close', () => liveClients.delete(res));
    return;
  }
  if (method === 'GET' && pathname === '/api/leaderboard') {
    const period = url.searchParams.get('period') === 'weekly' ? 'weekly' : 'alltime';
    const user = requestUser(req);
    return json(res, 200, computeLeaderboard(period, user?.id || null));
  }

  if (method === 'POST' && (pathname === '/api/auth/register' || pathname === '/api/auth/login')) {
    const scope = pathname.endsWith('register') ? 'register' : 'login';
    if (!rateAllowed(req, scope, 8, 60_000)) return json(res, 429, { error: 'มีคำขอมากเกินไป กรุณาลองใหม่ภายหลัง' });
    const body = await readJson(req);
    const email = String(body.email || '').trim().toLowerCase();
    const password = String(body.password || '');
    if (!/^\S+@\S+\.\S+$/.test(email) || email.length > 254) return json(res, 400, { error: 'รูปแบบอีเมลไม่ถูกต้อง' });
    if (password.length < 8 || password.length > 128) return json(res, 400, { error: 'รหัสผ่านต้องมี 8–128 ตัวอักษร' });

    if (scope === 'register') {
      if (db.prepare('SELECT id FROM users WHERE email=?').get(email)) return json(res, 409, { error: 'อีเมลนี้มีบัญชีแล้ว กรุณาเข้าสู่ระบบ' });
      const name = String(body.name || '').trim().slice(0, 30) || email.split('@')[0];
      const salt = crypto.randomBytes(16);
      const derived = await scrypt(password, salt, 64, { N: 16384, r: 8, p: 1 });
      // Re-check after async password hashing to avoid duplicate registration races.
      if (db.prepare('SELECT id FROM users WHERE email=?').get(email)) return json(res, 409, { error: 'อีเมลนี้มีบัญชีแล้ว กรุณาเข้าสู่ระบบ' });
      const id = crypto.randomUUID();
      db.prepare(`INSERT INTO users(id,email,display_name,password_salt,password_hash,created_at)
        VALUES(?,?,?,?,?,?)`).run(id, email, name, salt.toString('hex'), Buffer.from(derived).toString('hex'), Date.now());
      const user = db.prepare('SELECT * FROM users WHERE id=?').get(id);
      const token = createSessionToken(id);
      return json(res, 201, { user: safeUser(user), token });
    }

    const row = db.prepare('SELECT * FROM users WHERE email=?').get(email);
    if (!row) return json(res, 401, { error: 'อีเมลหรือรหัสผ่านไม่ถูกต้อง' });
    const candidate = await scrypt(password, Buffer.from(row.password_salt, 'hex'), 64, { N: 16384, r: 8, p: 1 });
    const expected = Buffer.from(row.password_hash, 'hex');
    if (expected.length !== candidate.length || !crypto.timingSafeEqual(expected, candidate)) return json(res, 401, { error: 'อีเมลหรือรหัสผ่านไม่ถูกต้อง' });
    const token = createSessionToken(row.id);
    return json(res, 200, { user: safeUser(row), token });
  }

  if (method === 'POST' && pathname === '/api/auth/logout') {
    const token = bearerToken(req) || parseCookies(req.headers.cookie).solomon_sid;
    if (token) db.prepare('DELETE FROM sessions WHERE token_hash=?').run(hashToken(token));
    clearSessionCookie(res);
    return json(res, 200, { ok: true });
  }

  if (method === 'GET' && pathname === '/api/me') {
    const user = requestUser(req);
    if (!user) return json(res, 401, { error: 'กรุณาเข้าสู่ระบบก่อนใช้งาน' });
    return json(res, 200, { user: safeUser(user) });
  }

  if (method === 'GET' && pathname === '/api/game/pool') {
    const level = url.searchParams.get('level');
    const subject = url.searchParams.get('subject') || 'all';
    const difficulty = url.searchParams.get('difficulty') || 'all';
    if (!validLevel(level) || !validSubject(subject) || !validDifficulty(difficulty)) return json(res, 400, { error: 'ตัวเลือกเกมไม่ถูกต้อง' });
    const pool = questions.filter(q => q.level === level && (subject === 'all' || q.subject === subject) && (difficulty === 'all' || q.difficulty === difficulty));
    return json(res, 200, { count: pool.length });
  }

  if (pathname.startsWith('/api/game/')) {
    const user = requestUser(req);
    if (!user) return json(res, 401, { error: 'กรุณาเข้าสู่ระบบก่อนเล่นและบันทึกดาว' });
    if (method === 'POST' && pathname === '/api/game/start') {
      if (!rateAllowed(req, `game:${user.id}`, 20, 60_000)) return json(res, 429, { error: 'เริ่มเกมบ่อยเกินไป กรุณาพักสักครู่' });
      const body = await readJson(req);
      const level = body.level, subject = body.subject || 'all', difficulty = body.difficulty || 'all';
      const count = Number(body.count || 5);
      if (!validLevel(level) || !validSubject(subject) || !validDifficulty(difficulty) || ![5, 10, 15].includes(count)) return json(res, 400, { error: 'กรุณาเลือกระดับ วิชา ความยาก และจำนวนข้อให้ถูกต้อง' });
      // Starting again after a refresh discards an unfinished round; uncompleted rounds earn no stars.
      for (const [oldId, oldRound] of activeRounds) {
        if (oldRound.userId === user.id) activeRounds.delete(oldId);
      }
      const pool = questions.filter(q => q.level === level && (subject === 'all' || q.subject === subject) && (difficulty === 'all' || q.difficulty === difficulty));
      if (!pool.length) return json(res, 404, { error: 'ไม่มีโจทย์ในตัวเลือกนี้' });
      const selected = pickQuestions(pool, count);
      const roundId = crypto.randomUUID();
      activeRounds.set(roundId, {
        userId: user.id, level, subject, difficulty, questions: selected, answers: [], nextIndex: 0,
        streakAtStart: Number(user.current_streak), startedAt: Date.now(), expiresAt: Date.now() + 60 * 60 * 1000
      });
      return json(res, 200, { roundId, questions: selected.map(publicQuestion), total: selected.length, level, subject, difficulty });
    }

    const match = pathname.match(/^\/api\/game\/([0-9a-f-]+)\/(answer|finish)$/i);
    if (match && method === 'POST') {
      const [, roundId, action] = match;
      const round = activeRounds.get(roundId);
      if (!round || round.userId !== user.id || round.expiresAt < Date.now()) return json(res, 404, { error: 'ไม่พบรอบเกมนี้หรือรอบหมดเวลาแล้ว' });
      if (action === 'answer') {
        const body = await readJson(req);
        const q = round.questions[round.nextIndex];
        if (!q) return json(res, 409, { error: 'ตอบครบทุกข้อแล้ว' });
        if (body.questionId !== q.id) return json(res, 409, { error: 'ลำดับคำถามไม่ถูกต้อง กรุณาโหลดรอบใหม่' });
        const choiceIndex = Number(body.choiceIndex);
        if (!Number.isInteger(choiceIndex) || choiceIndex < 0 || choiceIndex >= q.opts.length) return json(res, 400, { error: 'ตัวเลือกคำตอบไม่ถูกต้อง' });
        const correct = choiceIndex === q.answer;
        round.answers.push({ questionId: q.id, choiceIndex, correct });
        round.nextIndex += 1;
        let streak = round.streakAtStart;
        for (const answer of round.answers) streak = answer.correct ? streak + 1 : 0;
        const base = { easy: 1, medium: 2, hard: 3 }[q.difficulty] || 2;
        let starsEarned = correct ? base : 0;
        if (correct && streak % 3 === 0) starsEarned += 2;
        if (correct && streak % 5 === 0) starsEarned += 3;
        return json(res, 200, {
          questionId: q.id, correct, correctIndex: q.answer, correctAnswer: q.opts[q.answer], explanation: q.why,
          starsEarned, streak, answered: round.nextIndex, total: round.questions.length, isLast: round.nextIndex === round.questions.length
        });
      }

      if (round.nextIndex !== round.questions.length || round.answers.length !== round.questions.length) return json(res, 409, { error: 'กรุณาตอบคำถามให้ครบก่อนสรุปรอบ' });
      let streak = round.streakAtStart, bestFromRound = 0, stars = 0;
      for (let i = 0; i < round.answers.length; i++) {
        const answer = round.answers[i], question = round.questions[i];
        if (answer.correct) {
          streak += 1; bestFromRound = Math.max(bestFromRound, streak);
          stars += ({ easy: 1, medium: 2, hard: 3 }[question.difficulty] || 2);
          if (streak % 3 === 0) stars += 2;
          if (streak % 5 === 0) stars += 3;
        } else streak = 0;
      }
      const correct = round.answers.filter(a => a.correct).length;
      const now = Date.now();
      db.exec('BEGIN IMMEDIATE');
      try {
        db.prepare(`UPDATE users SET total_stars=total_stars+?,current_streak=?,best_streak=MAX(best_streak,?),
          total_games=total_games+1,total_correct=total_correct+?,total_questions=total_questions+? WHERE id=?`)
          .run(stars, streak, bestFromRound, correct, round.questions.length, user.id);
        db.prepare(`INSERT INTO score_events(id,user_id,stars,level,subject,difficulty,correct,total,created_at)
          VALUES(?,?,?,?,?,?,?,?,?)`).run(crypto.randomUUID(), user.id, stars, round.level, round.subject, round.difficulty, correct, round.questions.length, now);
        db.exec('COMMIT');
      } catch (error) { db.exec('ROLLBACK'); throw error; }
      activeRounds.delete(roundId);
      const updatedUser = db.prepare('SELECT * FROM users WHERE id=?').get(user.id);
      const result = { correct, total: round.questions.length, starsEarned: stars,
        won: correct >= Math.ceil(round.questions.length * 0.8), stats: safeUser(updatedUser).stats };
      broadcastLeaderboard();
      return json(res, 200, result);
    }
    return json(res, 404, { error: 'ไม่พบ API เกมนี้' });
  }

  return json(res, 404, { error: 'ไม่พบ API ที่ร้องขอ' });
}

const server = http.createServer(async (req, res) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');
  const host = req.headers.host || 'localhost';
  const url = new URL(req.url || '/', `http://${host}`);
  try {
    if (url.pathname.startsWith('/api/')) {
      const corsAllowed = applyCors(req, res);
      if (req.method === 'OPTIONS') {
        if (!corsAllowed) return json(res, 403, { error: 'Origin นี้ไม่ได้รับอนุญาตให้เรียก Solomon API' });
        res.writeHead(204, { 'Content-Length': '0' });
        return res.end();
      }
      // When CORS_ORIGINS is configured, only those browser origins may call the API.
      if (req.headers.origin && CORS_ORIGINS.size && !corsAllowed) {
        return json(res, 403, { error: 'Origin นี้ไม่ได้รับอนุญาตให้เรียก Solomon API' });
      }
      return await handleApi(req, res, url);
    }
    if (req.method !== 'GET' && req.method !== 'HEAD') return json(res, 405, { error: 'Method not allowed' });
    return serveStatic(url.pathname, res);
  } catch (error) {
    console.error(error);
    if (!res.headersSent) json(res, error.status || 500, { error: error.status ? error.message : 'เกิดข้อผิดพลาดภายในเซิร์ฟเวอร์' });
    else res.end();
  }
});

setInterval(() => {
  const heartbeat = `: keep-alive ${Date.now()}\n\n`;
  for (const client of [...liveClients]) {
    try { client.write(heartbeat); } catch { liveClients.delete(client); }
  }
  const now = Date.now();
  for (const [id, round] of activeRounds) if (round.expiresAt < now) activeRounds.delete(id);
  for (const [key, bucket] of rateBuckets) if (bucket.resetAt < now) rateBuckets.delete(key);
  db.prepare('DELETE FROM sessions WHERE expires_at < ?').run(now);
}, 25_000).unref();

server.listen(PORT, '0.0.0.0', () => {
  console.log(`Solomon is running at http://localhost:${PORT}`);
  console.log(`SQLite database: ${DB_FILE}`);
  console.log(`Question bank: ${questions.length} items`);
});

function shutdown() {
  for (const client of liveClients) { try { client.end(); } catch {} }
  db.close();
  server.close(() => process.exit(0));
}
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
