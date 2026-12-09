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
const gamification = fs.readFileSync(path.join(root, 'supabase/migrations/005_daily_gamification.sql'), 'utf8');
const checks = [
  ['HTML loads current config before app script', html.indexOf('config.js?v=5.4.0') >= 0 && html.indexOf('config.js?v=5.4.0') < html.indexOf('app.js?v=5.4.0')],
  ['Today dashboard has daily check-in and quest panel', html.includes('id="claimDailyCheckin"') && html.includes('id="dailyQuestList"')],
  ['Focus and Calm camera controls exist', /<input[^>]*id="calmVolume"[^>]*value="80"/.test(html) && html.includes('id="cameraConsentModal"') && html.includes('id="cameraCaptureModal"')],
  ['Tools navigation and page are removed', !html.includes('id="tab-tools"') && !html.includes('id="page-tools"') && !app.includes('Original mindful digital tools')],
  ['Camera consent precedes any camera permission request', app.indexOf("$('openMoodCamera').addEventListener") < app.indexOf("navigator.mediaDevices.getUserMedia") && html.includes('id="confirmCameraConsent"')],
  ['Camera stream is stopped during cleanup', app.includes('function stopMoodCamera()') && app.includes('stopMoodCamera();if(calmTimer)')],
  ['Registration and login fields exist', /id="authName"/.test(html) && /id="authEmail"/.test(html) && /id="authPassword"/.test(html)],
  ['Password confirmation exists', /id="authPasswordConfirm"/.test(html)],
  ['Frontend calls Supabase register and login endpoints', app.includes("'/api/auth/register'") && app.includes("'/api/auth/login'")],
  ['Access token is stored in sessionStorage', app.includes('sessionStorage.setItem(AUTH_TOKEN_KEY, result.token)')],
  ['Bearer token is sent to Edge Function', app.includes('headers.Authorization = `Bearer ${token}`')],
  ['Registration does not wait for email confirmation', !app.includes('result.requiresEmailConfirmation')],
  ['Daily check-in and quest claims use authenticated APIs', app.includes("apiRequest('/api/checkin'") && app.includes("'/api/daily'") && app.includes('/api/quests/')],
  ['Focus and Calm use server-timed sessions', app.includes("startRewardSession('focus'") && app.includes("startRewardSession('calm'") && edge.includes('complete_solomon_session')],
  ['Quiz questions are checked by the server', app.includes("mode:'quiz'") && app.includes("'/answer'") && app.includes("'/finish'") && edge.includes('r.game_type==="quiz"')],
  ['Star Game pays XP and coins', app.includes('result.xpEarned') && edge.includes('apply_solomon_reward')],
  ['Audio defaults to 80 percent with increased gain', /<input[^>]*id="calmVolume"[^>]*min="0"[^>]*max="100"[^>]*value="80"/.test(html) && app.includes(')*.95;')],
  ['Leaderboard refreshes every 15 seconds and shows levels', app.includes('},15000)') && html.includes('id="leaderboard"') && gamification.includes("'level',r.level")],
  ['Leaderboard API calls server-side aggregate RPC', edge.includes('admin.rpc("get_solomon_leaderboard"')],
  ['Server accepts Thai and social subjects', edge.includes('"thai","social"')],
  ['Signup requires an immediate Supabase session', edge.includes('if(!data.session)return fail(') && !edge.includes('requiresEmailConfirmation:true')],
  ['Daily rewards are idempotent', gamification.includes('unique (user_id, event_key)') && gamification.includes('on conflict(user_id,event_key) do nothing')],
  ['Daily check-in uses Bangkok date', gamification.includes("now() at time zone 'Asia/Bangkok'") && gamification.includes('claim_solomon_checkin')],
  ['Focus and Calm milestones are server verified', gamification.includes('array[25,50,120]') && gamification.includes('array[10,30,60]')],
  ['Quest claims are limited to one per day', gamification.includes('primary key (user_id, quest_date, quest_key)')],
  ['No service-role key is exposed in frontend config', !/(?:service_role|sb_secret_)\s*[:=]/i.test(config)]
];

let failed = 0;
for (const [label, ok] of checks) {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${label}`);
  if (!ok) failed++;
}
if (failed) process.exitCode = 1;
