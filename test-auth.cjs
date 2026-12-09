#!/usr/bin/env node
'use strict';
const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const http = require('node:http');

function getFreePort() {
  return new Promise((resolve, reject) => {
    const server = http.createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const port = server.address().port;
      server.close(error => error ? reject(error) : resolve(port));
    });
  });
}
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

(async () => {
  const port = await getFreePort();
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'solomon-ghpages-test-'));
  const origin = 'https://demo-owner.github.io';
  const child = spawn(process.execPath, ['index.js'], {
    cwd: __dirname,
    env: { ...process.env, PORT: String(port), DATA_DIR: dataDir, CORS_ORIGINS: origin, NODE_ENV: 'test' },
    stdio: ['ignore', 'pipe', 'pipe']
  });
  let logs = '';
  child.stdout.on('data', chunk => { logs += chunk.toString(); });
  child.stderr.on('data', chunk => { logs += chunk.toString(); });
  const base = `http://127.0.0.1:${port}`;
  const fail = message => { throw new Error(`${message}\n${logs}`); };
  const jsonHeaders = { 'Content-Type': 'application/json', Origin: origin };

  try {
    let healthy = false;
    for (let i = 0; i < 60; i++) {
      if (child.exitCode !== null) fail(`Server exited with code ${child.exitCode}`);
      try {
        const response = await fetch(`${base}/api/health`);
        if (response.ok) {
          const health = await response.json();
          if (health.version !== '4.5.0' || health.auth !== 'bearer-token' || health.database !== 'connected') fail('Health response is not v4.4 bearer mode');
          healthy = true;
          break;
        }
      } catch {}
      await sleep(150);
    }
    if (!healthy) fail('Server did not become healthy');
    const sameOriginHealth = await fetch(`${base}/api/health`, { headers: { Origin: base } });
    if (sameOriginHealth.status !== 200) fail(`Same-origin app request should pass without CORS allowlist, got ${sameOriginHealth.status}`);

    const preflight = await fetch(`${base}/api/auth/register`, {
      method: 'OPTIONS',
      headers: { Origin: origin, 'Access-Control-Request-Method': 'POST', 'Access-Control-Request-Headers': 'authorization,content-type' }
    });
    if (preflight.status !== 204) fail(`CORS preflight expected 204, got ${preflight.status}`);
    if (preflight.headers.get('access-control-allow-origin') !== origin) fail('CORS did not echo the allowed GitHub Pages origin');
    const allowedHeaders = preflight.headers.get('access-control-allow-headers') || '';
    if (!allowedHeaders.toLowerCase().includes('authorization')) fail('CORS does not allow Authorization header');

    const email = `tester-${Date.now()}@example.test`;
    const credentials = { name: 'Solomon Pages Tester', email, password: 'TestPassword!234' };
    const register = await fetch(`${base}/api/auth/register`, {
      method: 'POST', headers: jsonHeaders, body: JSON.stringify(credentials)
    });
    if (register.status !== 201) fail(`Register expected 201, got ${register.status}: ${await register.text()}`);
    const registerData = await register.json();
    if (typeof registerData.token !== 'string' || registerData.token.length < 32) fail('Register did not return a bearer token');
    if (register.headers.get('access-control-allow-origin') !== origin) fail('Register response did not include CORS origin');

    const authHeaders = { Origin: origin, Authorization: `Bearer ${registerData.token}` };
    const me = await fetch(`${base}/api/me`, { headers: authHeaders });
    if (me.status !== 200) fail(`Bearer session restore expected 200, got ${me.status}`);
    const meData = await me.json();
    if (meData.user.email !== email) fail('Session restore returned the wrong user');

    const leaderboard = await fetch(`${base}/api/leaderboard?period=alltime`, { headers: authHeaders });
    if (leaderboard.status !== 200) fail(`Authenticated leaderboard expected 200, got ${leaderboard.status}`);
    const leaderboardData = await leaderboard.json();
    if (leaderboardData.me?.id !== registerData.user.id) fail('Leaderboard did not recognize authenticated user');

    const duplicate = await fetch(`${base}/api/auth/register`, {
      method: 'POST', headers: jsonHeaders, body: JSON.stringify(credentials)
    });
    if (duplicate.status !== 409) fail(`Duplicate registration expected 409, got ${duplicate.status}`);

    const logout = await fetch(`${base}/api/auth/logout`, {
      method: 'POST', headers: { ...jsonHeaders, Authorization: `Bearer ${registerData.token}` }, body: '{}'
    });
    if (logout.status !== 200) fail(`Logout expected 200, got ${logout.status}`);
    const afterLogout = await fetch(`${base}/api/me`, { headers: authHeaders });
    if (afterLogout.status !== 401) fail(`Revoked bearer token should be rejected, got ${afterLogout.status}`);

    const login = await fetch(`${base}/api/auth/login`, {
      method: 'POST', headers: jsonHeaders,
      body: JSON.stringify({ email, password: credentials.password })
    });
    if (login.status !== 200) fail(`Login expected 200, got ${login.status}: ${await login.text()}`);
    const loginData = await login.json();
    if (loginData.user.id !== registerData.user.id) fail('Login did not return the registered account');
    if (typeof loginData.token !== 'string' || loginData.token.length < 32) fail('Login did not return a new bearer token');

    const wrongPassword = await fetch(`${base}/api/auth/login`, {
      method: 'POST', headers: jsonHeaders,
      body: JSON.stringify({ email, password: 'incorrect-password' })
    });
    if (wrongPassword.status !== 401) fail(`Wrong password expected 401, got ${wrongPassword.status}`);

    // Open the public real-time stream from the GitHub Pages origin.
    const streamController = new AbortController();
    const stream = await fetch(`${base}/api/leaderboard/stream`, {
      headers: { Origin: origin }, signal: streamController.signal
    });
    if (stream.status !== 200 || !String(stream.headers.get('content-type')).includes('text/event-stream')) fail('Leaderboard SSE stream did not open');
    if (stream.headers.get('access-control-allow-origin') !== origin) fail('Leaderboard SSE response is missing CORS headers');
    const streamReader = stream.body.getReader();
    const initialStreamChunk = await streamReader.read();
    if (initialStreamChunk.done || !new TextDecoder().decode(initialStreamChunk.value).includes('event: connected')) fail('Leaderboard SSE did not send connected event');

    // Exercise the server-verified game flow with the cross-origin bearer token.
    const gameHeaders = { ...jsonHeaders, Authorization: `Bearer ${loginData.token}` };
    const start = await fetch(`${base}/api/game/start`, {
      method: 'POST', headers: gameHeaders,
      body: JSON.stringify({ level: 'primary', subject: 'all', difficulty: 'all', count: 5 })
    });
    if (start.status !== 200) fail(`Game start expected 200, got ${start.status}: ${await start.text()}`);
    const round = await start.json();
    const sourceQuestions = JSON.parse(fs.readFileSync(path.join(__dirname, 'questions.json'), 'utf8'));
    for (const question of round.questions) {
      const sourceQuestion = sourceQuestions.find(item => item.id === question.id);
      if (!sourceQuestion) fail(`Question ${question.id} is missing from source question bank`);
      const answer = await fetch(`${base}/api/game/${round.roundId}/answer`, {
        method: 'POST', headers: gameHeaders,
        body: JSON.stringify({ questionId: question.id, choiceIndex: sourceQuestion.answer })
      });
      if (answer.status !== 200) fail(`Game answer expected 200, got ${answer.status}: ${await answer.text()}`);
      const answerData = await answer.json();
      if (!answerData.correct) fail(`Known correct answer was rejected for question ${question.id}`);
    }
    const finish = await fetch(`${base}/api/game/${round.roundId}/finish`, {
      method: 'POST', headers: gameHeaders, body: '{}'
    });
    if (finish.status !== 200) fail(`Game finish expected 200, got ${finish.status}: ${await finish.text()}`);
    const finishData = await finish.json();
    if (finishData.correct !== 5 || finishData.total !== 5 || finishData.starsEarned <= 0) fail('Game finish did not award expected score');
    const rankedAfterGame = await fetch(`${base}/api/leaderboard?period=alltime`, { headers: gameHeaders });
    const rankedAfterGameData = await rankedAfterGame.json();
    if (rankedAfterGameData.me?.points !== finishData.starsEarned) fail('Leaderboard score did not match verified game score');
    const realtimeMessage = await Promise.race([streamReader.read(), sleep(1500).then(() => null)]);
    if (!realtimeMessage || realtimeMessage.done || !new TextDecoder().decode(realtimeMessage.value).includes('leaderboard:update')) fail('Leaderboard stream did not broadcast the score update');
    streamController.abort();

    const deniedOrigin = await fetch(`${base}/api/auth/register`, {
      method: 'OPTIONS', headers: { Origin: 'https://malicious.example', 'Access-Control-Request-Method': 'POST' }
    });
    if (deniedOrigin.status !== 403) fail(`Unconfigured origin should be denied, got ${deniedOrigin.status}`);

    console.log('PASS: API health reports v4.4.0 bearer-token mode');
    console.log('PASS: same-origin app requests work without adding the Render host to CORS allowlist');
    console.log('PASS: GitHub Pages CORS preflight permits Authorization and Content-Type');
    console.log('PASS: account registration returns a bearer token');
    console.log('PASS: session restore through Authorization: Bearer');
    console.log('PASS: authenticated leaderboard recognizes current player');
    console.log('PASS: duplicate registration blocked (409)');
    console.log('PASS: logout revokes bearer token');
    console.log('PASS: login returns a fresh bearer token');
    console.log('PASS: incorrect password rejected (401)');
    console.log('PASS: server-verified game round works with cross-origin bearer token');
    console.log('PASS: completed game score is reflected in shared leaderboard');
    console.log('PASS: GitHub Pages origin receives real-time leaderboard SSE update');
    console.log('PASS: unconfigured browser origin rejected (403)');
  } finally {
    child.kill('SIGTERM');
    await Promise.race([new Promise(resolve => child.once('exit', resolve)), sleep(2000)]);
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
})().catch(error => {
  console.error(error.stack || error.message || error);
  process.exitCode = 1;
});
