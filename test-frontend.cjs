#!/usr/bin/env node
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const root = __dirname;
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const app = fs.readFileSync(path.join(root, 'app.js'), 'utf8');
const config = fs.readFileSync(path.join(root, 'config.js'), 'utf8');
const edge = fs.readFileSync(path.join(root, 'supabase/functions/solomon-api/index.ts'), 'utf8');
const leaderboard = fs.readFileSync(path.join(root, 'supabase/functions/solomon-leaderboard/index.ts'), 'utf8');
const mockMigration = fs.readFileSync(path.join(root, 'supabase/migrations/010_mock_exams_and_question_bank.sql'), 'utf8');
const extraQuestions = fs.readFileSync(path.join(root, 'supabase/migrations/011_expand_question_bank.sql'), 'utf8');
const moreQuestions = fs.readFileSync(path.join(root, 'supabase/migrations/012_expand_question_bank_again.sql'), 'utf8');
const questionAuditMigration = fs.readFileSync(path.join(root, 'supabase/migrations/016_question_bank_audit_and_filter_alignment.sql'), 'utf8');
const curatedQuestionsMigration = fs.readFileSync(path.join(root, 'supabase/migrations/017_add_curated_practice_questions.sql'), 'utf8');
const subtopicQuestionsMigration = fs.readFileSync(path.join(root, 'supabase/migrations/018_expand_subtopic_question_bank.sql'), 'utf8');
const xpLeaderboardMigration = fs.readFileSync(path.join(root, 'supabase/migrations/013_global_xp_leaderboard.sql'), 'utf8');
const migration = fs.readFileSync(path.join(root, 'supabase/migrations/004_leaderboard_rpc.sql'), 'utf8');
const gamification = fs.readFileSync(path.join(root, 'supabase/migrations/005_daily_gamification.sql'), 'utf8');
const checks = [
  ['HTML loads config before app script', html.indexOf('config.js?v=') >= 0 && html.indexOf('config.js?v=') < html.indexOf('app.js?v=')],
  ['Today dashboard has daily check-in and quest panel', html.includes('id="claimDailyCheckin"') && html.includes('id="dailyQuestList"')],
  ['Focus and Calm camera controls exist', /<input[^>]*id="calmVolume"[^>]*value="80"/.test(html) && html.includes('id="cameraConsentModal"') && html.includes('id="cameraCaptureModal"')],
  ['Tools navigation and page are removed', !html.includes('id="tab-tools"') && !html.includes('id="page-tools"') && !app.includes('Original mindful digital tools')],
  ['Camera consent precedes any camera permission request', app.indexOf("$('openMoodCamera').addEventListener") < app.indexOf("navigator.mediaDevices.getUserMedia") && html.includes('id="confirmCameraConsent"')],
  ['Camera stream is stopped during cleanup', app.includes('function stopMoodCamera()') && app.includes('stopMoodCamera();if(calmTimer)')],
  ['Registration and login fields exist', /id="authName"/.test(html) && /id="authEmail"/.test(html) && /id="authPassword"/.test(html)],
  ['Password confirmation exists', /id="authPasswordConfirm"/.test(html)],
  ['Frontend uses server-side Supabase Auth endpoints for signup and login', app.includes("authMode==='register'?'/api/auth/register':'/api/auth/login'") && !app.includes('supabaseAuthRequest')],
  ['Successful auth requires a real server-issued token and user ID', app.includes("typeof result.token!=='string'") && app.includes('!result.user?.id')],
  ['Expired or invalid restored sessions clear the stale token', app.includes('sessionStorage.removeItem(AUTH_TOKEN_KEY);}catch{}loadUserData();')],
  ['Access token is stored in sessionStorage', app.includes('sessionStorage.setItem(AUTH_TOKEN_KEY,result.token)')],
  ['Bearer token is sent to Edge Function', app.includes('headers.Authorization = `Bearer ${token}`')],
  ['Registration does not wait for email confirmation', !app.includes('result.requiresEmailConfirmation')],
  ['Daily check-in and quest claims use authenticated APIs', app.includes("apiRequest('/api/checkin'") && app.includes("'/api/daily'") && app.includes('/api/quests/')],
  ['Focus and Calm use server-timed sessions', app.includes("startRewardSession('focus'") && app.includes("startRewardSession('calm'") && edge.includes('complete_solomon_session')],
  ['Quiz questions are checked by the server', app.includes("mode:'quiz'") && app.includes("'/answer'") && app.includes("'/finish'") && edge.includes('r.game_type==="quiz"')],
  ['Star Game pays XP and coins', app.includes('result.xpEarned') && edge.includes('apply_solomon_reward')],
  ['Audio defaults to 80 percent with increased gain', /<input[^>]*id="calmVolume"[^>]*min="0"[^>]*max="100"[^>]*value="80"/.test(html) && app.includes(')*.95;')],
  ['Leaderboard refreshes and displays player levels', app.includes('},60000)') && html.includes('id="leaderboard"') && app.includes('LV.')],
  ['Global leaderboard is a separate page outside Star Game', html.includes('id="tab-leaderboard"') && html.includes('id="page-leaderboard"') && !html.slice(html.indexOf('id="page-game"'),html.indexOf('id="page-leaderboard"')).includes('online-rank-panel')],
  ['Leaderboard displays only rank, registered display name, and lifetime EXP', app.includes('item.totalXp') && app.includes("+' EXP'") && xpLeaderboardMigration.includes('p.display_name') && xpLeaderboardMigration.includes('p.total_xp') && !app.slice(app.indexOf('function renderLeaderboardRows'),app.indexOf('function showGameQuestion')).includes('LV.')],
  ['Leaderboard RPC includes registered profiles with zero EXP and orders by total EXP', xpLeaderboardMigration.includes('coalesce(p.total_xp, 0)') && xpLeaderboardMigration.includes('from public.profiles p') && xpLeaderboardMigration.includes('order by coalesce(p.total_xp, 0) desc') && !xpLeaderboardMigration.includes('limit 500')],
  ['Leaderboard API calls server-side aggregate RPC', leaderboard.includes('admin.rpc("get_solomon_xp_leaderboard"')],
  ['Server accepts Thai and social subjects', edge.includes('"thai","social"')],
  ['Signup requires an immediate Supabase session', edge.includes('if(!data.session)return fail(') && !edge.includes('requiresEmailConfirmation:true')],
  ['Daily rewards are idempotent', gamification.includes('unique (user_id, event_key)') && gamification.includes('on conflict(user_id,event_key) do nothing')],
  ['Daily check-in uses Bangkok date', gamification.includes("now() at time zone 'Asia/Bangkok'") && gamification.includes('claim_solomon_checkin')],
  ['Focus and Calm milestones are server verified', gamification.includes('array[25,50,120]') && gamification.includes('array[10,30,60]')],
  ['Quest claims are limited to one per day', gamification.includes('primary key (user_id, quest_date, quest_key)')],
  ['Timed Mock Exam UI has timer, pass criteria, and result workspace', html.includes('id="mockTimer"') && html.includes('id="mockPass"') && html.includes('id="mockResult"')],
  ['Mock exam exposes grade and difficulty filters without a subtopic selector', html.includes('id="mockGrade"') && !html.includes('id="mockTopic"') && html.includes('id="mockDifficulty"') && app.includes('grade:$("mockGrade").value') && !app.includes('topic:$("mockTopic").value')],
  ['Quiz track changes refresh dependent grade options', app.includes("refreshQuizSubfilters();\n    updateQuizAvailability();")],
  ['University grade selector offers only years 1–4 and defaults to year 1', app.includes("university:[['u1','ปี 1'],['u2','ปี 2'],['u3','ปี 3'],['u4','ปี 4']]") && app.includes('old:items[0][0]')],
  ['Server rejects university years 5–6 in all exam question pools', edge.includes('university:["u1","u2","u3","u4"]') && edge.split('if(level==="university")q=q.in("grade",gradesByLevel.university)').length===3 && edge.includes('if(level==="university")query=query.in("grade",gradesByLevel.university)')],
  ['Question bank validates answer structure and tracks provenance', edge.includes('validQuestion=') && edge.includes('source_type') && edge.includes('review_status')],
  ['Question-bank migration distinguishes generated content and estimated grades', fs.existsSync(path.join(root,'supabase/migrations/015_question_bank_quality_and_provenance.sql')) && fs.readFileSync(path.join(root,'supabase/migrations/015_question_bank_quality_and_provenance.sql'),'utf8').includes('difficulty_estimate')],
  ['Mock exam uses server-side timing, scoring, and certificate verification', edge.includes('path==="/api/mock/start"') && edge.includes('mock_exam_attempts') && edge.includes('certificateMatch') && edge.includes('mock_exam_completed')],
  ['Question bank adds 480 questions across six subjects and four tracks', (mockMigration.match(/\('mock-/g)||[]).length===120 && (extraQuestions.match(/\('mock-/g)||[]).length===120 && (moreQuestions.match(/\('mock-/g)||[]).length===240],
  ['Mock exam resumes after refresh and can print certificates', app.includes('resumeMockExam') && app.includes('solomon_mock_attempt') && app.includes('window.print()')],
  ['No service-role key is exposed in frontend config', !/(?:service_role|sb_secret_)\s*[:=]/i.test(config)],
  ['Server keeps an internal other-topic category for each subject', edge.includes('topicsBySubject') && edge.includes('math:["arithmetic","algebra","geometry","statistics","calculus","linear_algebra","other"]') && edge.includes('science:["biology","chemistry","physics","earth_space","other"]') && edge.includes('english:["vocabulary","grammar","reading","writing","other"]') && edge.includes('thai:["grammar_th","reading_th","literature","other"]') && edge.includes('social:["history","geography","civics","economics","other"]') && edge.includes('iq:["patterns","logic","spatial","other"]')],
  ['Quiz and mock exam support larger practice sets', html.includes('value="50">50 ข้อ') && html.includes('value="100">100 ข้อ') && edge.includes('[5,10,15,20,30,50]') && edge.includes('[10,20,30,50,100]')],
  ['Mock exam subject filter has one change handler and does not force 10 questions', (app.match(/\$\("mockSubject"\)\.addEventListener\("change"/g)||[]).length===1 && !app.includes('Number(option.value)>10')],
  ['Server rejects invalid subject-topic and grade-level combinations', edge.includes('selectionIsValid') && edge.includes('topicsBySubject') && edge.includes('gradesByLevel')],
  ['Question provenance is shown for generated and official content', app.includes('q.sourceNote') && edge.includes('sourceNote:q.source_note') && edge.includes('source_type,source_url,source_year,source_note,review_status')],
  ['Audit migration fixes confirmed answer-key errors and fills grade/topic metadata', questionAuditMigration.includes("mock-general-math-001") && questionAuditMigration.includes("grade_assignment='difficulty_estimate'") && questionAuditMigration.includes("else 'other' end")],
  ['Question bank adds 36 structured practice questions with explicit sources', (curatedQuestionsMigration.match(/\('practice-017-/g)||[]).length===36 && curatedQuestionsMigration.includes('needs_review') && curatedQuestionsMigration.includes('O-NET')],
  ['Subtopic expansion adds 36 more questions across six subjects', (subtopicQuestionsMigration.match(/\('practice-018-/g)||[]).length===36 && ['math','science','english','thai','social','iq'].every(subject=>subtopicQuestionsMigration.includes('practice-018-'+subject+'-'))],
  ['Question taxonomy correction preserves uncertain labels and blocks cross-subject topics', subtopicQuestionsMigration.includes('else topic') && subtopicQuestionsMigration.includes("set topic='other'") && subtopicQuestionsMigration.includes("topic not in ('arithmetic','algebra','geometry','statistics','calculus','linear_algebra','other')")]
];

let failed = 0;
for (const [label, ok] of checks) {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${label}`);
  if (!ok) failed++;
}
if (failed) process.exitCode = 1;
