#!/usr/bin/env node
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const root = __dirname;
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const app = fs.readFileSync(path.join(root, 'app.js'), 'utf8');
const config = fs.readFileSync(path.join(root, 'config.js'), 'utf8');
const edge = fs.readFileSync(path.join(root, 'supabase/functions/solomon-api/index.ts'), 'utf8');
const migration = fs.readFileSync(path.join(root, 'supabase/migrations/004_leaderboard_rpc.sql'), 'utf8');
const checks = [
  ['HTML loads Supabase config before app', html.indexOf('config.js?v=5.2.0') >= 0 && html.indexOf('config.js?v=5.1.0') < html.indexOf('app.js?v=5.2.0')],
  ['Registration and login fields exist', /id="authName"/.test(html) && /id="authEmail"/.test(html) && /id="authPassword"/.test(html)],
  ['Password confirmation exists', /id="authPasswordConfirm"/.test(html)],
  ['Frontend calls Supabase register and login endpoints', app.includes("'/api/auth/register'") && app.includes("'/api/auth/login'")],
  ['Access token is stored in sessionStorage', app.includes('sessionStorage.setItem(AUTH_TOKEN_KEY, result.token)')],
  ['Bearer token is sent to Edge Function', app.includes('headers.Authorization = `Bearer ${token}`')],
  ['Missing public Supabase config is detected', app.includes('!SUPABASE_URL || !SUPABASE_KEY')],
  ['Registration does not wait for email confirmation', !app.includes('result.requiresEmailConfirmation')],
  ['Leaderboard refreshes every 15 seconds', app.includes('},15000)') && app.includes("document.visibilityState==='visible'")],
  ['Leaderboard API calls server-side aggregate RPC', edge.includes('admin.rpc("get_solomon_leaderboard"')],
  ['Server accepts Thai and social subjects', edge.includes('"thai","social"')],
  ['Signup requires an immediate Supabase session', edge.includes('if(!data.session)return fail(') && !edge.includes('requiresEmailConfirmation:true')],
  ['Leaderboard RPC ranks weekly and all-time scores', migration.includes('date_trunc(\'week\', now())') && migration.includes('row_number()')],
  ['No service-role key is exposed in frontend config', !/(?:service_role|sb_secret_)\s*[:=]/i.test(config)]
];
let failed = 0;
for (const [label, ok] of checks) {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${label}`);
  if (!ok) failed++;
}
if (failed) process.exitCode = 1;
