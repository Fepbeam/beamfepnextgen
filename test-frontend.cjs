#!/usr/bin/env node
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const root = __dirname;
const html = fs.readFileSync(path.join(root, 'public/index.html'), 'utf8');
const app = fs.readFileSync(path.join(root, 'public/app.js'), 'utf8');
const config = fs.readFileSync(path.join(root, 'public/config.js'), 'utf8');
const checks = [
  ['HTML loads config before app', html.indexOf('config.js?v=4.4.0') >= 0 && html.indexOf('config.js?v=4.4.0') < html.indexOf('app.js?v=4.4.0')],
  ['Registration name field exists', /id="authName"/.test(html)],
  ['Email field exists', /id="authEmail"/.test(html)],
  ['Password and confirmation fields exist', /id="authPassword"/.test(html) && /id="authPasswordConfirm"/.test(html)],
  ['Register endpoint is used', app.includes("'/api/auth/register'")],
  ['Login endpoint is used', app.includes("'/api/auth/login'")],
  ['Bearer token stored in sessionStorage', app.includes("sessionStorage.setItem(AUTH_TOKEN_KEY, result.token)")],
  ['Bearer token sent in Authorization header', app.includes('headers.Authorization = `Bearer ${token}`')],
  ['Cross-site fetch does not rely on third-party cookies', app.includes("credentials: 'omit'")],
  ['Public SSE stream does not require cross-origin cookies', app.includes("new EventSource(apiUrl('/api/leaderboard/stream'))")],
  ['API base can be configured', config.includes('apiBase')],
  ['405 gives actionable diagnostics', app.includes('HTTP 405') && app.includes('public/config.js')]
];
let failed = 0;
for (const [label, ok] of checks) {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${label}`);
  if (!ok) failed++;
}
if (failed) process.exitCode = 1;
