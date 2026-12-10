'use strict';

  // ---------- Helpers and local storage ----------
  const $ = (id) => document.getElementById(id);
  const STORAGE = { users:'solomon_users_v2', session:'solomon_session_v2', theme:'solomon_theme_v2', rankings:'solomon_rankings_v2' };
  // Migrate data created by MindfulTech Hub so existing progress is not lost.
  const LEGACY_STORAGE = { users:'mthub_users_v2', session:'mthub_session_v2', theme:'mthub_theme_v2', rankings:'mthub_rankings_v2' };
  try { Object.keys(STORAGE).forEach(key=>{if(localStorage.getItem(STORAGE[key])===null){const oldValue=localStorage.getItem(LEGACY_STORAGE[key]);if(oldValue!==null)localStorage.setItem(STORAGE[key],oldValue);}}); } catch {}
  const todayKey = () => { const d=new Date(); return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`; };
  const clockTime = (iso=new Date().toISOString()) => new Date(iso).toLocaleTimeString('th-TH',{hour:'2-digit',minute:'2-digit'});
  const readJSON = (key,fallback) => { try { const v=localStorage.getItem(key); return v?JSON.parse(v):fallback; } catch { return fallback; } };
  const writeJSON = (key,value) => { try { localStorage.setItem(key,JSON.stringify(value)); return true; } catch { return false; } };
  // Supabase Edge Function adapter. Set projectUrl and publishableKey in config.js.
  const SUPABASE_URL = String(window.SOLOMON_CONFIG?.projectUrl || '').trim().replace(/\/+$/, '');
  const SUPABASE_KEY = String(window.SOLOMON_CONFIG?.publishableKey || '').trim();
  const AUTH_TOKEN_KEY = 'solomon_supabase_access_token_v1';
  const getAuthToken = () => { try { return sessionStorage.getItem(AUTH_TOKEN_KEY) || ''; } catch { return ''; } };
  const apiUrl = (path) => {
    if (!SUPABASE_URL || !SUPABASE_KEY) throw new Error('กรุณาตั้งค่า Supabase Project URL และ Publishable Key ใน config.js ก่อนใช้งานบัญชีออนไลน์');
    return `${SUPABASE_URL}/functions/v1/solomon-api?path=${encodeURIComponent(path)}`;
  };
  async function apiRequest(url, options={}) {
    const headers = { ...(options.headers || {}), apikey: SUPABASE_KEY };
    const token = getAuthToken();
    if (token) headers.Authorization = `Bearer ${token}`;
    const config = { method: options.method || 'GET', headers, cache: 'no-store' };
    if (options.body !== undefined) { headers['Content-Type']='application/json'; config.body=JSON.stringify(options.body); }
    let response;
    try { response=await fetch(apiUrl(url),config); }
    catch { throw new Error('เชื่อมต่อ Supabase ไม่สำเร็จ กรุณาตรวจ Project URL และการตั้งค่า Edge Function'); }
    const raw=await response.text(); let payload={}; let isJson=false;
    try { payload=raw?JSON.parse(raw):{}; isJson=true; } catch {}
    if(!response.ok) { const error=new Error(payload.error || `Supabase ตอบกลับ HTTP ${response.status}`); error.status=response.status; error.code=payload.code||''; error.payload=payload; throw error; }
    if(!isJson) throw new Error('Supabase ไม่ได้ส่งข้อมูล JSON กลับมา');
    return payload;
  }

  // Supabase Auth REST handles POST sign-in/sign-up independently of the app Edge Function.
  async function supabaseAuthRequest(mode, body) {
    if (!SUPABASE_URL || !SUPABASE_KEY) throw new Error('กรุณาตั้งค่า Supabase Project URL และ Publishable Key ใน config.js');
    const isRegister=mode==='register';
    const endpoint=isRegister?'/auth/v1/signup':'/auth/v1/token?grant_type=password';
    let response;
    try {
      response=await fetch(`${SUPABASE_URL}${endpoint}`,{
        method:'POST',
        headers:{apikey:SUPABASE_KEY,'Content-Type':'application/json'},
        body:JSON.stringify(isRegister?{email:body.email,password:body.password,data:{display_name:body.name}}:{email:body.email,password:body.password}),
        cache:'no-store'
      });
    } catch {
      throw new Error('เชื่อมต่อระบบบัญชี Supabase ไม่สำเร็จ กรุณาตรวจการเชื่อมต่ออินเทอร์เน็ต');
    }
    const raw=await response.text();let payload={};
    try{payload=raw?JSON.parse(raw):{};}catch{}
    if(!response.ok){
      const message=payload.msg||payload.message||payload.error_description||payload.error||'ไม่สามารถเข้าสู่ระบบได้';
      const translated={
        'Invalid login credentials':'อีเมลหรือรหัสผ่านไม่ถูกต้อง',
        'Email not confirmed':'กรุณายืนยันอีเมลก่อนเข้าสู่ระบบ',
        'User already registered':'อีเมลนี้มีบัญชีอยู่แล้ว กรุณาเข้าสู่ระบบ',
        'Password should be at least 6 characters':'รหัสผ่านสั้นเกินไป'
      };
      throw new Error(translated[message]||message);
    }
    if(!payload.access_token){
      if(isRegister&&payload.user)return {confirmationRequired:true,user:payload.user};
      throw new Error('Supabase ยังไม่ได้ส่งโทเคนเข้าสู่ระบบ กรุณาตรวจการตั้งค่า Email Confirmation');
    }
    return {token:payload.access_token,user:payload.user,confirmationRequired:false};
  }

  // Dedicated leaderboard Edge Function; isolated from the main Solomon API.
  async function leaderboardRequest(period='weekly') {
    if (!SUPABASE_URL || !SUPABASE_KEY) throw new Error('กรุณาตั้งค่า Supabase ก่อนใช้งานระบบจัดอันดับ');
    const headers={ apikey: SUPABASE_KEY, Accept:'application/json' };
    const token=getAuthToken();
    if(token) headers.Authorization=`Bearer ${token}`;
    const endpoint=`${SUPABASE_URL}/functions/v1/solomon-leaderboard?period=${encodeURIComponent(period)}`;
    let response;
    try {
      response=await fetch(endpoint,{method:'GET',headers,cache:'no-store'});
      // Older deployments/proxies may reject one verb. The dedicated function now accepts both.
      if(response.status===405){
        response=await fetch(`${SUPABASE_URL}/functions/v1/solomon-leaderboard`,{
          method:'POST',headers:{...headers,'Content-Type':'application/json'},
          body:JSON.stringify({period}),cache:'no-store'
        });
      }
    } catch {
      throw new Error('เชื่อมต่อระบบจัดอันดับไม่สำเร็จ กรุณาตรวจสอบ URL และการ Deploy ฟังก์ชัน solomon-leaderboard');
    }
    const raw=await response.text();let payload={};let isJson=false;
    try { payload=raw?JSON.parse(raw):{};isJson=true; } catch {}
    if(!response.ok){
      const message=payload.error||`ระบบจัดอันดับตอบกลับ HTTP ${response.status}`;
      const error=new Error(message);error.status=response.status;error.code=payload.code||'';throw error;
    }
    if(!isJson)throw new Error('ระบบจัดอันดับส่งข้อมูลไม่ถูกต้อง');
    return payload;
  }
  let serverOnline = false;
  let leaderboardPeriod = 'weekly';
  let liveStream = null;
  let realtimeClient = null;
  let realtimeRefreshTimer = null;
  let realtimeConnected = false;
  let lastLeaderboardSnapshot = { period: null, ids: new Set() };
  let lastRankSnapshot = { period: null, rank: null, points: null };
  let rankNoticeTimer = null;
  const safeText = (value) => String(value ?? '');
  const currentDateLabel = new Date().toLocaleDateString('th-TH',{weekday:'long',year:'numeric',month:'long',day:'numeric'});
  $('todayDate').textContent = currentDateLabel;

  // User authentication and ranked game scores are server-backed. Private diary data remains device-local.
  let currentUser = null;
  let data = null;
  const defaultData = () => ({ mood:null, moodPhoto:null, logs:[], stars:0, games:0, currentStreak:0, bestStreak:0, badges:[], quizRuns:0, quizCorrect:0, rankingScore:0 });
  const userDataKey = () => `solomon_data_v2_${currentUser ? encodeURIComponent(currentUser.email) : 'guest'}`;
  function loadUserData(){ const key=userDataKey();let stored=readJSON(key,null);if(!stored){const legacyKey=key.replace(/^solomon_data_v2_/,'mthub_data_v2_');stored=readJSON(legacyKey,null);if(stored)writeJSON(key,stored);}data=Object.assign(defaultData(),stored||{});renderDashboard();renderGameStats(); }
  function saveUserData(){ writeJSON(userDataKey(),data); renderDashboard(); renderGameStats(); }
  let dailyState=null,dailyRefreshBusy=false,dailyQuestCache=[],lastDailyServerDate='';
  const bangkokDateKey=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Bangkok',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date());
  let rewardToastTimer=null;
  function showRewardToast({xp=0,coins=0,stars=0,message='',milestones=[]}={}){
    const bits=[];if(xp)bits.push(`+${xp} EXP`);if(coins)bits.push(`+${coins} 🪙`);if(stars)bits.push(`+${stars} ⭐`);
    if(milestones.length)bits.push(`Milestone ${milestones.map(x=>x.minutes+' นาที').join(' · ')}`);
    const details=bits.join(' · ');
    $('rewardToast').textContent=message?(details?message+' · '+details:message):(details?'🎉 รับรางวัลแล้ว · '+details:'🎉 ทำสำเร็จแล้ว!');
    $('rewardToast').classList.remove('hidden');$('rewardToast').classList.add('visible');
    if(rewardToastTimer)clearTimeout(rewardToastTimer);
    rewardToastTimer=setTimeout(()=>{$('rewardToast').classList.remove('visible');setTimeout(()=>$('rewardToast').classList.add('hidden'),250);},4200);
  }
  function applyGamificationStats(stats={}){
    const xp=Number(stats.totalXp??stats.total_xp??stats.xp??0);
    const coins=Number(stats.totalCoins??stats.total_coins??stats.coins??0);
    const level=Number(stats.level??(Math.floor(Math.sqrt(Math.max(0,xp)/100))+1));
    const streak=Number(stats.loginStreak??stats.login_streak??0);
    $('totalXp').textContent=xp.toLocaleString('th-TH');$('totalCoins').textContent=coins.toLocaleString('th-TH')+' 🪙';
    $('userLevel').textContent='LV. '+level;$('loginStreak').textContent=streak+' วัน';
    const floorXp=Math.pow(level-1,2)*100,nextXp=Math.pow(level,2)*100,within=Math.max(0,xp-floorXp),needed=Math.max(1,nextXp-floorXp);
    $('xpProgressLabel').textContent=`${within.toLocaleString('th-TH')} / ${needed.toLocaleString('th-TH')} EXP`;
    $('xpNextLevel').textContent=`อีก ${Math.max(0,nextXp-xp).toLocaleString('th-TH')} EXP เพื่อเลเวลถัดไป`;
    $('xpProgressBar').style.width=Math.min(100,within/needed*100)+'%';
  }
  function renderDailyQuests(quests=[]){
    dailyQuestCache=quests;$('dailyQuestList').replaceChildren();
    const claimed=quests.filter(q=>q.claimed).length;$('questCount').textContent=`${claimed} / ${quests.length} รับแล้ว`;
    if(!quests.length){
      if(!currentUser){
        const samples=[
          {icon:'🎯',title:'โฟกัสให้ครบ 25 นาที',description:'แบ่งเวลาให้ตัวเองได้จดจ่อกับสิ่งสำคัญ',rewardXp:20,rewardCoins:10},
          {icon:'🌿',title:'พักใจ 10 นาที',description:'หยุดพัก หายใจลึก ๆ และผ่อนคลาย',rewardXp:15,rewardCoins:8},
          {icon:'⭐',title:'ทำกิจกรรมให้สำเร็จ 1 อย่าง',description:'เล่นเกมดาวหรือฝึกตอบคำถามให้จบ',rewardXp:15,rewardCoins:10}
        ];
        samples.forEach(q=>{
          const card=document.createElement('article');card.className='quest-item quest-preview';
          const head=document.createElement('div');head.className='quest-item-head';
          const icon=document.createElement('span');icon.className='quest-preview-icon';icon.textContent=q.icon;
          const copy=document.createElement('div');copy.className='quest-preview-copy';
          const title=document.createElement('strong');title.className='quest-item-title';title.textContent=q.title;
          const desc=document.createElement('p');desc.className='quest-item-description';desc.textContent=q.description;
          copy.append(title,desc);head.append(icon,copy);card.append(head);
          const meta=document.createElement('div');meta.className='quest-item-meta';meta.textContent='รางวัลตัวอย่าง · +'+q.rewardXp+' EXP · '+q.rewardCoins+' 🪙';card.append(meta);
          $('dailyQuestList').append(card);
        });
        const note=document.createElement('div');note.className='quest-preview-note';
        note.textContent='เข้าสู่ระบบเพื่อสุ่มรับ 3 ภารกิจจริงของวันนี้ พร้อมบันทึกความคืบหน้าและรับรางวัล';
        const login=document.createElement('button');login.type='button';login.className='primary-btn';login.textContent='เข้าสู่ระบบเพื่อเริ่มภารกิจ';
        login.addEventListener('click',()=>{showAuthMode('login');$('authModal').showModal();});
        note.append(login);$('dailyQuestList').append(note);
      }else{
        const p=document.createElement('p');p.className='small muted';p.textContent='ยังไม่มีภารกิจให้แสดงในขณะนี้';$('dailyQuestList').append(p);
      }
      return;
    }
    quests.forEach(q=>{
      const card=document.createElement('div');card.className='quest-item';
      const head=document.createElement('div');head.className='quest-item-head';
      const left=document.createElement('div');const title=document.createElement('div');title.className='quest-item-title';title.textContent=q.title;
      const desc=document.createElement('p');desc.className='quest-item-description';desc.textContent=q.description;left.append(title,desc);
      head.append(left);
      if(q.claimed){const done=document.createElement('span');done.className='quest-done';done.textContent='รับแล้ว ✓';head.append(done);}
      else if(q.completed){const button=document.createElement('button');button.type='button';button.className='primary-btn quest-claim';button.dataset.claimQuest=q.id;button.textContent='รับรางวัล';head.append(button);}
      card.append(head);
      const meta=document.createElement('div');meta.className='quest-item-meta';
      const count=document.createElement('span');count.textContent=`${Math.min(q.progress,q.target)} / ${q.target} ${q.unit}`;
      const reward=document.createElement('span');reward.textContent=`+ ${q.rewardXp} EXP · ${q.rewardCoins} 🪙`;meta.append(count,reward);card.append(meta);
      const track=document.createElement('div');track.className='quest-progress';const fill=document.createElement('div');fill.style.width=Math.min(100,Number(q.progress||0)/q.target*100)+'%';track.append(fill);card.append(track);$('dailyQuestList').append(card);
    });
  }
  async function refreshDailyPanel(){
    if(!currentUser){dailyState=null;applyGamificationStats({});$('dailyAccountHint').textContent='เข้าสู่ระบบเพื่อสะสม EXP และรับรางวัลข้ามอุปกรณ์';$('checkinStatus').textContent='เข้าสู่ระบบเพื่อรับของวันนี้';$('claimDailyCheckin').disabled=false;$('claimDailyCheckin').textContent='เข้าสู่ระบบ';renderDailyQuests([]);return;}
    if(dailyRefreshBusy)return;dailyRefreshBusy=true;
    try{
      const result=await apiRequest('/api/daily');dailyState=result;lastDailyServerDate=result.date||lastDailyServerDate;applyGamificationStats(result.profile||{});
      $('dailyAccountHint').textContent='รางวัลและความคืบหน้าบันทึกในบัญชีออนไลน์';$('checkinStatus').classList.remove('checkin-error');$('claimDailyCheckin').removeAttribute('data-retry-daily');$('checkinStatus').textContent=result.checkinAvailable?'กดรับของขวัญประจำวันและนับ Streak':'รับของวันนี้แล้ว · กลับมาใหม่หลังเที่ยงคืน';
      $('claimDailyCheckin').disabled=!result.checkinAvailable;$('claimDailyCheckin').textContent=result.checkinAvailable?'รับของวันนี้':'รับแล้ว ✓';renderDailyQuests(result.quests||[]);
    }catch(error){
      const message=error.message||'โหลดข้อมูลรางวัลไม่ได้';
      const status=Number(error.status||0);
      const missing=status===404||/ไม่พบ API|HTTP 404|404/i.test(message);
      const unauthorized=status===401||/HTTP 401|401|انتهت|غير مصرح|جلسة/i.test(message);
      const serverError=status>=500;
      $('dailyAccountHint').textContent=missing?'ไม่พบ API ของขวัญประจำวัน กรุณาตรวจสอบการ Deploy ฟังก์ชัน solomon-api':unauthorized?'เซสชันหมดอายุหรือยังไม่ได้เข้าสู่ระบบ':'ไม่สามารถโหลดข้อมูลรางวัลได้';
      const detail=error.payload&&error.payload.path? ` (เซิร์ฟเวอร์ได้รับ ${error.payload.method||'ไม่ทราบ method'} ${error.payload.path})`:''; const routes=error.payload&&Array.isArray(error.payload.available)?` รองรับ: ${error.payload.available.join(', ')}`:''; $('checkinStatus').textContent=missing?`เซิร์ฟเวอร์ไม่พบเส้นทาง API /api/daily${detail}${routes}`:unauthorized?'กรุณาเข้าสู่ระบบใหม่ แล้วลองอีกครั้ง':serverError?'เซิร์ฟเวอร์หรือฐานข้อมูลขัดข้อง กรุณาตรวจสอบ Logs และ Migration 005':'โหลดสถานะของขวัญวันนี้ไม่สำเร็จ กรุณาลองอีกครั้ง';
      $('checkinStatus').classList.add('checkin-error');
      $('claimDailyCheckin').disabled=false;
      $('claimDailyCheckin').textContent='ลองโหลดอีกครั้ง';
      $('claimDailyCheckin').setAttribute('data-retry-daily','true');
    }
    finally{dailyRefreshBusy=false;}
  }
  window.setInterval(()=>{
    if(currentUser&&document.visibilityState==='visible'&&lastDailyServerDate&&bangkokDateKey()!==lastDailyServerDate){
      lastDailyServerDate=bangkokDateKey();
      refreshDailyPanel();
      showRewardToast({message:'🌅 เริ่มวันใหม่แล้ว! ภารกิจประจำวันชุดใหม่พร้อมให้ทำ'});
    }
  },30000);
  async function claimDailyQuest(key){
    try{const result=await apiRequest(`/api/quests/${encodeURIComponent(key)}/claim`,{method:'POST',body:{}});
      showRewardToast({xp:result.xpEarned||0,coins:result.coinsEarned||0,message:'🎯 รับรางวัลภารกิจประจำวันแล้ว!'});
      if(result.stats)applyGamificationStats(result.stats);await refreshDailyPanel();renderLeaderboard();
    }catch(error){showRewardToast({message:error.message||'รับรางวัลไม่สำเร็จ'});}
  }
  $('dailyQuestList').addEventListener('click',e=>{const button=e.target.closest('[data-claim-quest]');if(button)claimDailyQuest(button.dataset.claimQuest);});
  $('claimDailyCheckin').addEventListener('click',async()=>{
    if(!currentUser){showAuthMode('login');$('authMessage').textContent='เข้าสู่ระบบก่อนเพื่อรับรางวัลรายวัน';$('authModal').showModal();return;}
    if($('claimDailyCheckin').dataset.retryDaily==='true'){
      $('claimDailyCheckin').disabled=true;
      $('checkinStatus').classList.remove('checkin-error');
      $('checkinStatus').textContent='กำลังตรวจสอบการเชื่อมต่อ...';
      await refreshDailyPanel();return;
    }
    $('claimDailyCheckin').disabled=true;
    try{const result=await apiRequest('/api/checkin',{method:'POST',body:{}});
      if(result.stats)applyGamificationStats(result.stats);
      showRewardToast({xp:result.xpEarned||0,coins:result.coinsEarned||0,message:result.applied?`🎁 รับของรายวันแล้ว · Streak ${result.streak} วัน`:'รับของวันนี้ไปแล้ว'});
      await refreshDailyPanel();renderLeaderboard();
    }catch(error){const missing=Number(error.status)===404;const detail=error.payload&&error.payload.path?` (เซิร์ฟเวอร์ได้รับ ${error.payload.method||'ไม่ทราบ method'} ${error.payload.path})`:'';$('checkinStatus').textContent=missing?`ไม่พบ API สำหรับรับของขวัญ${detail}`:Number(error.status)===401?'กรุณาเข้าสู่ระบบใหม่ก่อนรับของขวัญ':'รับของรายวันไม่สำเร็จ กรุณาลองอีกครั้ง';$('checkinStatus').classList.add('checkin-error');$('claimDailyCheckin').disabled=false;}
  });
  function renderMoodPhoto(){
    const photo=data.moodPhoto&&data.moodPhoto.date===todayKey()?data.moodPhoto.dataUrl:'';
    $('moodPhotoPreview').classList.toggle('hidden',!photo);
    if(photo){$('moodPhotoPreview').src=photo;$('moodPhotoStatus').textContent='บันทึกภาพของวันนี้ไว้ในอุปกรณ์นี้แล้ว';}
    else{$('moodPhotoPreview').removeAttribute('src');$('moodPhotoStatus').textContent='ภาพจะเก็บไว้ในอุปกรณ์นี้ และไม่อัปโหลดขึ้นเซิร์ฟเวอร์';}
  }
  async function startRewardSession(type,minutes){
    if(!currentUser)return null;
    try{
      const result=await apiRequest('/api/session/start',{method:'POST',body:{type,minutes}});
      return result.sessionId||null;
    }catch(error){showRewardToast({message:error.message||'เริ่มบันทึกรางวัลไม่สำเร็จ'});return null;}
  }
  async function completeRewardSession(sessionId){
    if(!sessionId)return;
    try{
      const result=await apiRequest(`/api/session/${encodeURIComponent(sessionId)}/finish`,{method:'POST',body:{}});
      if(result.stats)applyGamificationStats(result.stats);
      showRewardToast({xp:result.xpEarned||0,coins:result.coinsEarned||0,milestones:result.milestones||[],message:`🎉 จบช่วง${result.sessionType==='focus'?'โฟกัส':'พักใจ'} ${result.minutes} นาทีแล้ว`});
      await refreshDailyPanel();renderLeaderboard();
    }catch(error){showRewardToast({message:error.message||'ยืนยันรางวัลไม่สำเร็จ'});}
  }
  async function cancelRewardSession(sessionId){
    if(!sessionId||!currentUser)return;
    try{await apiRequest(`/api/session/${encodeURIComponent(sessionId)}/cancel`,{method:'POST',body:{}});}catch{}
  }
  function logActivity(type,label,detail=''){
    data.logs.push({date:todayKey(),time:clockTime(),type,label,detail});
    if(data.logs.length>1200) data.logs=data.logs.slice(-1200);
    saveUserData();
  }
  function getTodayLogs(){ return data.logs.filter(item=>item.date===todayKey()); }
  function renderDashboard(){
    const logs=getTodayLogs();
    const focus=logs.filter(x=>x.type==='focus').reduce((sum,x)=>sum+(Number(x.minutes)||0),0);
    $('todayFocus').innerHTML=`${focus} <small style="font-size:13px;font-weight:500">นาที</small>`;
    $('todayGames').textContent=logs.filter(x=>x.type==='game').length;
    $('todayQuizzes').textContent=logs.filter(x=>x.type==='quiz').length;
    $('totalStars').textContent=`${data.stars} ⭐`;
    if(data.mood && data.mood.date===todayKey()){
      $('moodQuestion').querySelector('#moodGrid').classList.add('hidden');
      $('moodConfirm').classList.add('hidden');
      $('moodSaved').classList.remove('hidden');
      $('moodSaved').textContent=`บันทึกแล้ววันนี้: ${data.mood.emoji} ${data.mood.value} · ขอบคุณที่ใส่ใจความรู้สึกตัวเอง`;
      $('moodQuestion').querySelector('h3').textContent='ขอบคุณที่เช็กอินกับตัวเอง';
    } else {
      $('moodQuestion').querySelector('#moodGrid').classList.remove('hidden');
      $('moodSaved').classList.add('hidden');
      $('moodConfirm').classList.add('hidden');
      $('moodQuestion').querySelector('h3').textContent='ตอนนี้อารมณ์โดยรวมของคุณเป็นแบบไหน?';
    }
    renderMoodPhoto();
  }
  function renderDiary(){
    const logs=getTodayLogs();
    const focus=logs.filter(x=>x.type==='focus').reduce((s,x)=>s+(Number(x.minutes)||0),0);
    $('diarySummary').textContent=`${currentDateLabel} · โฟกัส ${focus} นาที · เล่นเกม ${logs.filter(x=>x.type==='game').length} ตา · ทำข้อสอบ ${logs.filter(x=>x.type==='quiz').length} ครั้ง · อารมณ์ ${data.mood&&data.mood.date===todayKey()?data.mood.emoji+' '+data.mood.value:'ยังไม่ได้บันทึก'}`;
    const photo=data.moodPhoto&&data.moodPhoto.date===todayKey()?data.moodPhoto.dataUrl:'';
    $('diaryMoodPhoto').classList.toggle('hidden',!photo);if(photo)$('diaryMoodPhoto').src=photo;else $('diaryMoodPhoto').removeAttribute('src');
    const box=$('diaryEntries'); box.replaceChildren();
    if(!logs.length){box.innerHTML='<p class="small muted" style="padding:14px 0">ยังไม่มีกิจกรรมที่บันทึกในวันนี้ ลองเริ่มโฟกัสหรือทำแบบทดสอบสั้น ๆ ได้เลย</p>';return;}
    [...logs].reverse().forEach(item=>{
      const row=document.createElement('div'); row.className='log-entry';
      const left=document.createElement('div'); const title=document.createElement('strong'); title.textContent=item.label; left.appendChild(title);
      if(item.detail){const detail=document.createElement('div');detail.className='small muted';detail.textContent=item.detail;left.appendChild(detail);}
      const time=document.createElement('span');time.className='small muted';time.textContent=item.time;
      row.append(left,time);box.appendChild(row);
    });
  }
  $('brandButton').addEventListener('click',()=>{renderDiary();$('diaryModal').showModal();});
  $('openDiary').addEventListener('click',()=>{renderDiary();$('diaryModal').showModal();});
  document.querySelectorAll('[data-close]').forEach(btn=>btn.addEventListener('click',()=>$(btn.dataset.close).close()));

  // ---------- Theme: slowly transition between light and dark ----------
  function setTheme(theme){
    document.documentElement.classList.add('theme-smooth');
    document.documentElement.dataset.theme=theme;
    localStorage.setItem(STORAGE.theme,theme);
    $('themeToggle').textContent=theme==='dark'?'☀️ โหมดสว่าง':'🌙 โหมดมืด';
    document.querySelector('meta[name="theme-color"]').content=theme==='dark'?'#151B19':'#F8F9FA';
    window.setTimeout(()=>document.documentElement.classList.remove('theme-smooth'),1800);
  }
  setTheme(readJSON(STORAGE.theme,null)||localStorage.getItem(STORAGE.theme)||'light');
  $('themeToggle').addEventListener('click',()=>setTheme(document.documentElement.dataset.theme==='dark'?'light':'dark'));

  // ---------- Tabs ----------
  const tabButtons=[...document.querySelectorAll('[role="tab"]')];
  function openPage(tab){tabButtons.forEach(b=>{const active=b===tab;b.setAttribute('aria-selected',String(active));});document.querySelectorAll('[role="tabpanel"]').forEach(p=>p.classList.toggle('hidden',p.id!==tab.getAttribute('aria-controls')));}
  tabButtons.forEach((tab,i)=>{
    tab.addEventListener('click',()=>openPage(tab));
    tab.addEventListener('keydown',e=>{let n=i;if(e.key==='ArrowRight')n=(i+1)%tabButtons.length;else if(e.key==='ArrowLeft')n=(i-1+tabButtons.length)%tabButtons.length;else return;e.preventDefault();openPage(tabButtons[n]);tabButtons[n].focus();});
  });


  // ---------- Daily randomized missions and collectible shop ----------
  function renderShopGuestPreview(){
    const items=[
      {kind:'title',name:'จอมโฟกัส',description:'สำหรับผู้พิชิตภารกิจโฟกัส',icon:'🎯',price:120},
      {kind:'title',name:'พลังแสงตะวัน',description:'สดใสและพร้อมเติบโตทุกวัน',icon:'🌞',price:160},
      {kind:'title',name:'นักล่าดวงดาว',description:'สำหรับผู้สะสมดาวอย่างตั้งใจ',icon:'⭐',price:200},
      {kind:'decoration',name:'ท้องฟ้าสดใส',description:'กรอบและเงาโทนฟ้าอ่อน',icon:'☁️',price:100},
      {kind:'decoration',name:'แสงตะวัน',description:'แต่งหน้าเว็บด้วยเส้นขอบสีเหลือง',icon:'🌻',price:130},
      {kind:'decoration',name:'มหาสมุทร',description:'พื้นหลังไล่เฉดฟ้าแบบทะเล',icon:'🌊',price:180}
    ];
    $('shopWallet').textContent='🪙 เข้าสู่ระบบ';
    $('shopStatus').textContent='ตัวอย่างของสะสม · เข้าสู่ระบบเพื่อดูเหรียญและซื้อไอเทม';
    $('shopItems').replaceChildren();
    items.forEach(item=>{
      const el=document.createElement('article');el.className='shop-item shop-item-preview';
      const top=document.createElement('div');top.className='shop-item-top';
      const icon=document.createElement('span');icon.className='shop-item-icon';icon.textContent=item.icon;
      const info=document.createElement('div');const title=document.createElement('h3');title.textContent=item.name;
      const desc=document.createElement('p');desc.textContent=item.description;info.append(title,desc);top.append(icon,info);
      const foot=document.createElement('div');foot.className='shop-item-foot';
      const price=document.createElement('span');price.className='shop-price';price.textContent='🪙 '+item.price;
      const action=document.createElement('button');action.type='button';action.className='secondary-btn';action.textContent=item.kind==='title'?'ดูตัวอย่าง Title':'ดูของตกแต่ง';action.disabled=true;
      foot.append(price,action);el.append(top,foot);$('shopItems').append(el);
    });
    const cta=document.createElement('div');cta.className='shop-login-card';
    const heading=document.createElement('h3');heading.textContent='พร้อมสะสมของชิ้นโปรดหรือยัง?';
    const desc=document.createElement('p');desc.textContent='เข้าสู่ระบบเพื่อใช้เหรียญที่สะสม ซื้อไอเทม และสวมใส่ของตกแต่งในหน้าเว็บ';
    const button=document.createElement('button');button.type='button';button.className='primary-btn';button.textContent='เข้าสู่ระบบเพื่อเปิดร้านค้า';
    button.addEventListener('click',()=>{showAuthMode('login');$('authModal').showModal();});
    cta.append(heading,desc,button);$('shopItems').append(cta);
  }
  async function refreshCollectibleShop(){
    if(!$('shopItems'))return;
    if(!currentUser){renderShopGuestPreview();return;}
    $('shopStatus').textContent='กำลังโหลดของสะสม…';
    try{
      const result=await apiRequest('/api/shop');
      $('shopWallet').textContent='🪙 '+Number(result.profile?.totalCoins||0).toLocaleString('th-TH');
      $('shopEquippedTitle').textContent=result.profile?.equippedTitle||'นักเดินทางหน้าใหม่';
      $('shopEquippedDecoration').textContent=result.profile?.equippedDecoration==='sunshine'?'🌞':result.profile?.equippedDecoration==='ocean'?'🌊':result.profile?.equippedDecoration==='sky'?'☁️':'✨';
      applyEquippedCosmetics(result.profile);
      $('shopItems').replaceChildren();
      result.items.forEach(item=>{
        const owned=result.owned.includes(item.id),el=document.createElement('article');el.className='shop-item';
        const top=document.createElement('div');top.className='shop-item-top';
        const icon=document.createElement('span');icon.className='shop-item-icon';icon.textContent=item.icon;
        const info=document.createElement('div');const title=document.createElement('h3');title.textContent=item.name;
        const desc=document.createElement('p');desc.textContent=item.description;info.append(title,desc);top.append(icon,info);
        const foot=document.createElement('div');foot.className='shop-item-foot';
        const price=document.createElement('span');price.className='shop-price';price.textContent=owned?'เป็นเจ้าของแล้ว':'🪙 '+Number(item.price).toLocaleString('th-TH');
        const action=document.createElement('button');action.type='button';action.className=owned?'secondary-btn':'primary-btn';action.textContent=owned?(item.kind==='title'?'ใช้ Title':'ใช้ของตกแต่ง'):'ซื้อ';
        action.disabled=owned&&((item.kind==='title'&&result.profile?.equippedTitleId===item.id)||(item.kind==='decoration'&&result.profile?.equippedDecorationId===item.id));
        action.addEventListener('click',()=>shopAction(item.id,owned?'equip':'buy'));
        foot.append(price,action);el.append(top,foot);$('shopItems').append(el);
      });
      $('shopStatus').textContent='ของสะสมที่ซื้อแล้วจะอยู่กับบัญชีของคุณ';
    }catch(error){
      const message=error.message||'โหลดร้านค้าไม่สำเร็จ';
      const apiMissing=/ไม่พบ API|HTTP 404|404/i.test(message);
      const unauthorized=/เข้าสู่ระบบ|HTTP 401|401/i.test(message);
      $('shopStatus').textContent=apiMissing?'ระบบร้านค้ายังรอเปิด API กรุณาลองใหม่ภายหลัง':unauthorized?'เซสชันหมดอายุ กรุณาเข้าสู่ระบบอีกครั้ง':'โหลดร้านค้าไม่สำเร็จ · '+message;
      $('shopItems').replaceChildren();
      const state=document.createElement('div');state.className='shop-error-card';
      const icon=document.createElement('span');icon.className='shop-error-icon';icon.textContent=apiMissing?'🛠️':unauthorized?'🔐':'📡';
      const title=document.createElement('h3');title.textContent=apiMissing?'ร้านค้ากำลังเตรียมเปิดให้บริการ':unauthorized?'กรุณาเข้าสู่ระบบใหม่':'ยังโหลดข้อมูลร้านค้าไม่ได้';
      const desc=document.createElement('p');desc.textContent=apiMissing?'หน้าเว็บพร้อมแล้ว แต่ระบบเชื่อมต่อร้านค้าบนเซิร์ฟเวอร์ยังไม่พร้อม ของสะสมของคุณไม่ได้หายไป':unauthorized?'เข้าสู่ระบบอีกครั้งเพื่อโหลดเหรียญและคลังของสะสม':'ตรวจสอบการเชื่อมต่อแล้วกดลองใหม่อีกครั้ง';
      const retry=document.createElement('button');retry.type='button';retry.className='secondary-btn';retry.textContent='ลองโหลดอีกครั้ง';retry.addEventListener('click',refreshCollectibleShop);
      state.append(icon,title,desc,retry);
      if(unauthorized){const login=document.createElement('button');login.type='button';login.className='primary-btn';login.textContent='เข้าสู่ระบบ';login.addEventListener('click',()=>{showAuthMode('login');$('authModal').showModal();});state.append(login);}
      $('shopItems').append(state);
    }
  }
  async function shopAction(itemId,action){
    try{
      const result=await apiRequest('/api/shop',{method:'POST',body:{itemId,action}});
      if(result.stats)applyGamificationStats(result.stats);
      showRewardToast({message:action==='buy'?'🛍️ ซื้อของสะสมเรียบร้อย!':'✨ เปลี่ยนของตกแต่งเรียบร้อย!'});
      await refreshCollectibleShop();await refreshDailyPanel();
    }catch(error){showRewardToast({message:error.message||'ทำรายการไม่สำเร็จ'});}
  }
  $('tab-shop')?.addEventListener('click',refreshCollectibleShop);

  // ---------- Mood check-in: choose once, then confirm ----------
  const moodInfo={สดใส:'😊',สงบ:'😌',มีพลัง:'⚡',เหนื่อย:'😮‍💨',กังวล:'😟',เศร้า:'🌧️'};
  let pendingMood=null;
  document.querySelectorAll('.mood-choice').forEach(btn=>btn.addEventListener('click',()=>{
    if(data.mood&&data.mood.date===todayKey())return;
    pendingMood=btn.dataset.mood;
    document.querySelectorAll('.mood-choice').forEach(b=>b.classList.toggle('selected',b===btn));
    $('moodConfirmText').textContent=`คุณเลือก “${moodInfo[pendingMood]} ${pendingMood}” อารมณ์นี้ตรงกับความรู้สึกจริง ๆ ในตอนนี้ใช่ไหม?`;
    $('moodConfirm').classList.remove('hidden');
  }));
  $('changeMood').addEventListener('click',()=>{$('moodConfirm').classList.add('hidden');pendingMood=null;document.querySelectorAll('.mood-choice').forEach(b=>b.classList.remove('selected'));});
  $('confirmMood').addEventListener('click',async()=>{
    if(!pendingMood)return;
    data.mood={date:todayKey(),value:pendingMood,emoji:moodInfo[pendingMood]};
    logActivity('mood','เช็กอินอารมณ์',`${moodInfo[pendingMood]} ${pendingMood}`);pendingMood=null;renderDashboard();
    if(currentUser){
      try{const reward=await apiRequest('/api/activity',{method:'POST',body:{type:'mood'}});
        if(reward.applied){showRewardToast({xp:reward.xpEarned||0,coins:reward.coinsEarned||0,message:'💚 บันทึกอารมณ์วันนี้แล้ว'});if(reward.stats)applyGamificationStats(reward.stats);}
        await refreshDailyPanel();
      }catch(error){showRewardToast({message:error.message||'บันทึกกิจกรรมออนไลน์ไม่สำเร็จ'});}
    }else{$('dailyAccountHint').textContent='บันทึกอารมณ์ไว้ในอุปกรณ์นี้แล้ว · เข้าสู่ระบบเพื่อรับ EXP และทำภารกิจ';}
  });
  let moodCameraStream=null;
  function stopMoodCamera(){
    if(moodCameraStream){moodCameraStream.getTracks().forEach(track=>track.stop());moodCameraStream=null;}
    $('moodCameraVideo').srcObject=null;
  }
  $('openMoodCamera').addEventListener('click',()=>{$('cameraConsentModal').showModal();});
  $('cancelCameraConsent').addEventListener('click',()=>{$('cameraConsentModal').close();});
  $('confirmCameraConsent').addEventListener('click',async()=>{
    $('cameraConsentModal').close();$('cameraError').textContent='กำลังขออนุญาตเปิดกล้อง…';
    if(!navigator.mediaDevices||typeof navigator.mediaDevices.getUserMedia!=='function'){
      $('moodPhotoStatus').textContent='เบราว์เซอร์นี้ไม่รองรับกล้อง หรือไม่ได้เปิดผ่าน HTTPS';return;
    }
    try{
      moodCameraStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:'user',width:{ideal:1280},height:{ideal:720}},audio:false});
      $('moodCameraVideo').srcObject=moodCameraStream;await $('moodCameraVideo').play();
      $('cameraError').textContent='จัดตำแหน่งภาพ แล้วกดถ่ายภาพ';$('cameraCaptureModal').showModal();
    }catch(error){
      stopMoodCamera();
      const message=error.name==='NotAllowedError'||error.name==='PermissionDeniedError'?'คุณไม่ได้อนุญาตให้ใช้กล้อง สามารถกลับมาอนุญาตใหม่ได้ทุกเมื่อ':error.name==='NotFoundError'?'ไม่พบกล้องบนอุปกรณ์นี้':'เปิดกล้องไม่ได้ กรุณาตรวจสอบสิทธิ์กล้องและลองอีกครั้ง';
      $('moodPhotoStatus').textContent=message;
    }
  });
  function closeMoodCamera(){stopMoodCamera();if($('cameraCaptureModal').open)$('cameraCaptureModal').close();}
  $('closeMoodCamera').addEventListener('click',closeMoodCamera);
  $('cancelMoodCamera').addEventListener('click',closeMoodCamera);
  $('captureMoodPhoto').addEventListener('click',()=>{
    const video=$('moodCameraVideo');
    if(!video.videoWidth||!video.videoHeight){$('cameraError').textContent='กล้องยังไม่พร้อม ลองอีกครั้ง';return;}
    const maxSide=900,scale=Math.min(1,maxSide/Math.max(video.videoWidth,video.videoHeight));
    const canvas=document.createElement('canvas');canvas.width=Math.round(video.videoWidth*scale);canvas.height=Math.round(video.videoHeight*scale);
    const context=canvas.getContext('2d');if(!context){$('cameraError').textContent='บันทึกภาพไม่ได้บนเบราว์เซอร์นี้';return;}
    context.drawImage(video,0,0,canvas.width,canvas.height);
    const dataUrl=canvas.toDataURL('image/jpeg',0.78);
    data.moodPhoto={date:todayKey(),dataUrl};const saved=writeJSON(userDataKey(),data);closeMoodCamera();renderDashboard();renderDiary();
    $('moodPhotoStatus').textContent=saved?'บันทึกภาพวันนี้ไว้ในอุปกรณ์นี้แล้ว':'พื้นที่จัดเก็บไม่เพียงพอ กรุณาลบภาพเก่าหรือถ่ายภาพขนาดเล็กลง';
    showRewardToast({message:saved?'📷 บันทึกภาพวันนี้แล้ว (เก็บไว้ในอุปกรณ์นี้)':'บันทึกภาพไม่สำเร็จ'});
  });

  // ---------- Focus timers ----------
  let focusTimer=null, focusDeadline=0, focusRemaining=0, focusTotal=0, focusPhase='idle', focusModeRunning='direct', focusStartedAt=0, pomoCompleted=0, pomoWaiting='', focusSessionId=null;
  const minuteValue=(id,customId,min=1,max=180)=>{const custom=$(customId).value.trim();const n=custom===''?Number($(id).value):Number(custom);return Math.max(min,Math.min(max,Number.isFinite(n)?n:min));};
  document.querySelectorAll('.preset-group').forEach(group=>{
    group.querySelectorAll('button[data-value]').forEach(button=>button.addEventListener('click',()=>{
      group.querySelectorAll('button').forEach(b=>b.classList.toggle('active',b===button));$(group.dataset.target).value=button.dataset.value;$(group.dataset.custom).value='';
      if(group.dataset.target==='directMinutes'&&focusPhase==='idle')renderFocusClock(Number(button.dataset.value)*60);
    }));
    $(group.dataset.custom).addEventListener('input',()=>group.querySelectorAll('button').forEach(b=>b.classList.remove('active')));
  });
  $('focusMode').addEventListener('change',()=>{
    const mode=$('focusMode').value;
    $('directSettings').classList.toggle('hidden',mode!=='direct');$('warmupSettings').classList.toggle('hidden',mode!=='warmup');$('pomoSettings').classList.toggle('hidden',mode!=='pomodoro');
    if(focusPhase==='done'){focusPhase='idle';$('focusStart').dataset.next='';$('focusStart').textContent='เริ่มโฟกัส';$('focusHint').textContent='จัดโต๊ะ ปิดสิ่งรบกวน แล้วเริ่มทีละก้าว';renderFocusPhase();}
    if(focusPhase==='idle') renderFocusClock(mode==='warmup'?minuteValue('warmupMinutes','warmupCustom',1,30)*60:mode==='pomodoro'?Number($('pomoFocus').value)*60:minuteValue('directMinutes','directCustom')*60);
  });
  function renderFocusClock(seconds){const s=Math.max(0,Math.ceil(seconds));$('focusClock').textContent=`${String(Math.floor(s/60)).padStart(2,'0')}:${String(s%60).padStart(2,'0')}`;const pct=focusTotal?100*(focusTotal-s)/focusTotal:0;$('focusProgress').style.width=`${Math.max(0,Math.min(100,pct))}%`;}
  function focusStartCountdown(seconds,phase){focusPhase=phase;focusRemaining=seconds;focusTotal=seconds;focusDeadline=Date.now()+seconds*1000;focusStartedAt=Date.now();renderFocusPhase();renderFocusClock(seconds);$('focusStart').disabled=true;$('focusPause').disabled=false;$('focusPause').textContent='พักชั่วคราว';clearInterval(focusTimer);focusTimer=setInterval(tickFocus,250);}
  function renderFocusPhase(){const labels={warmup:'ตั้งสติก่อนเริ่มงาน',work:'กำลังโฟกัสงาน',pomoWork:'โพโมโดโร่ · ช่วงทำงาน',shortBreak:'พักสั้น',longBreak:'พักยาว',done:'จบช่วงเวลาแล้ว',idle:'พร้อมเริ่มโฟกัส'};$('focusPhase').textContent=labels[focusPhase]||'พร้อมเริ่ม';}
  function tickFocus(){focusRemaining=Math.max(0,Math.ceil((focusDeadline-Date.now())/1000));renderFocusClock(focusRemaining);if(focusRemaining<=0)finishFocusPhase();}
  async function startWorkAfterWarmup(){const mins=minuteValue('afterWarmupMinutes','afterWarmupCustom');$('focusStart').disabled=true;$('focusHint').textContent='ช่วงตั้งสติจบแล้ว ตอนนี้ถึงเวลาทำงานทีละอย่าง';$('focusNext').textContent='ดีมาก คุณได้เตรียมใจไว้แล้ว ช่วงโฟกัสงานเริ่มต่อโดยอัตโนมัติ';focusSessionId=await startRewardSession('focus',mins);focusStartCountdown(mins*60,'work');}
  function finishFocusPhase(){clearInterval(focusTimer);focusTimer=null;$('focusPause').disabled=true;$('focusStart').disabled=false;
    if(focusPhase==='warmup'){
      logActivity('warmup','ตั้งสติก่อนเริ่มงาน',`${Math.round(focusTotal/60)} นาที`);startWorkAfterWarmup();return;
    }
    if(focusPhase==='work'||focusPhase==='pomoWork'){
      const mins=Math.round(focusTotal/60);logActivity('focus',focusPhase==='pomoWork'?'โฟกัสงาน · โพโมโดโร่':'โฟกัสงาน',`${mins} นาที`,{minutes:mins});
      const completedSessionId=focusSessionId;focusSessionId=null;completeRewardSession(completedSessionId);
      // Correct focus activity duration is also stored in the minute field for summaries.
      const last=data.logs[data.logs.length-1];if(last)last.minutes=mins;saveUserData();checkBadges();
      if(focusPhase==='pomoWork'){
        pomoCompleted++;const rounds=Number($('pomoRounds').value);const breakMins=pomoCompleted%rounds===0?Number($('pomoLong').value):Number($('pomoShort').value);pomoWaiting='break';focusPhase='done';renderFocusPhase();$('focusClock').textContent='เสร็จแล้ว';$('focusHint').textContent=`จบรอบทำงานที่ ${pomoCompleted} แล้ว`; $('focusNext').innerHTML=`ครบช่วงโฟกัสแล้ว พัก ${breakMins} นาทีเพื่อชาร์จพลัง`;$('focusStart').textContent=`เริ่มพัก ${breakMins} นาที`;$('focusStart').dataset.next='break';$('focusStart').dataset.minutes=breakMins;$('focusStart').disabled=false;
      } else {focusPhase='done';renderFocusPhase();$('focusClock').textContent='เสร็จแล้ว';$('focusHint').textContent='คุณทำตามเวลาที่ตั้งไว้แล้ว พักสายตาสักครู่';$('focusNext').textContent='ยอดเยี่ยม ขอบคุณที่ให้เวลากับสิ่งสำคัญ';$('focusStart').textContent='เริ่มรอบใหม่';}
    } else if(focusPhase==='shortBreak'||focusPhase==='longBreak'){
      focusPhase='done';renderFocusPhase();$('focusClock').textContent='พักครบแล้ว';$('focusHint').textContent='พร้อมกลับไปทำงานเมื่อคุณพร้อม';$('focusStart').textContent='เริ่มโฟกัสรอบถัดไป';$('focusStart').dataset.next='work';$('focusStart').disabled=false;
    }
  }
  $('focusStart').addEventListener('click',async()=>{
    if(focusPhase==='done'&&$('focusStart').dataset.next==='break'){
      const mins=Number($('focusStart').dataset.minutes)||5;focusStartCountdown(mins*60,mins===Number($('pomoLong').value)&&pomoCompleted%Number($('pomoRounds').value)===0?'longBreak':'shortBreak');$('focusStart').textContent='เริ่มต่อ';$('focusNext').textContent='พักให้เต็มที่ ลุกยืดเส้นหรือมองไกล ๆ';return;
    }
    if(focusPhase==='done'&&$('focusStart').dataset.next==='work'){
      const mins=Number($('pomoFocus').value);focusSessionId=await startRewardSession('focus',mins);focusStartCountdown(mins*60,'pomoWork');$('focusStart').textContent='เริ่มต่อ';return;
    }
    if(focusPhase==='done'){focusPhase='idle';$('focusStart').textContent='เริ่มโฟกัส';$('focusStart').dataset.next='';}
    const mode=$('focusMode').value;focusModeRunning=mode;
    if(mode==='warmup'){const mins=minuteValue('warmupMinutes','warmupCustom',1,30);focusStartCountdown(mins*60,'warmup');$('focusHint').textContent='หายใจช้า ๆ จัดลำดับสิ่งที่ต้องทำ และวางสิ่งรบกวนไว้ก่อน';$('focusNext').textContent='เมื่อครบเวลา ระบบจะเริ่มช่วงโฟกัสงานต่อให้อัตโนมัติ';}
    else if(mode==='pomodoro'){const mins=Number($('pomoFocus').value);pomoCompleted=0;focusSessionId=await startRewardSession('focus',mins);focusStartCountdown(mins*60,'pomoWork');$('focusStart').textContent='เริ่มต่อ';$('focusNext').textContent='ทำงานหนึ่งอย่างจนจบช่วง แล้วพักสั้นหรือพักยาวตามรอบ';}
    else {const mins=minuteValue('directMinutes','directCustom');focusSessionId=await startRewardSession('focus',mins);focusStartCountdown(mins*60,'work');$('focusHint').textContent='ปิดสิ่งรบกวน แล้วให้ความสนใจกับงานตรงหน้า';}
  });
  $('focusPause').addEventListener('click',()=>{
    if($('focusPause').textContent==='ทำต่อ'){
      focusDeadline=Date.now()+focusRemaining*1000;focusTimer=setInterval(tickFocus,250);$('focusPause').textContent='พักชั่วคราว';$('focusStart').disabled=true;return;
    }
    if(!focusTimer)return;
    focusRemaining=Math.max(0,Math.ceil((focusDeadline-Date.now())/1000));clearInterval(focusTimer);focusTimer=null;$('focusPause').textContent='ทำต่อ';$('focusStart').disabled=true;renderFocusClock(focusRemaining);
  });
  $('focusReset').addEventListener('click',()=>{clearInterval(focusTimer);focusTimer=null;cancelRewardSession(focusSessionId);focusSessionId=null;focusPhase='idle';$('focusPause').disabled=true;$('focusStart').disabled=false;$('focusStart').textContent='เริ่มโฟกัส';$('focusStart').dataset.next='';$('focusPause').textContent='พักชั่วคราว';$('focusHint').textContent='จัดโต๊ะ ปิดสิ่งรบกวน แล้วเริ่มทีละก้าว';renderFocusPhase();const mode=$('focusMode').value;renderFocusClock(mode==='warmup'?minuteValue('warmupMinutes','warmupCustom',1,30)*60:mode==='pomodoro'?Number($('pomoFocus').value)*60:minuteValue('directMinutes','directCustom')*60);$('focusNext').textContent='💡 ช่วงตั้งสติไม่ใช่เวลาทำงาน ลองหายใจช้า ๆ จัดลำดับสิ่งที่จะทำ แล้วค่อยเริ่ม';});
  renderFocusClock(25*60);

  // ---------- Calm timer and generated ambient audio ----------
  let calmTimer=null,calmDeadline=0,calmRemain=0,calmTotal=0,audioContext=null,audioNodes=[],audioMasterGain=null,calmSessionId=null;
  function stopAmbient(){audioNodes.forEach(node=>{try{node.stop&&node.stop();node.disconnect&&node.disconnect();}catch{}});audioNodes=[];audioMasterGain=null;if(audioContext){audioContext.close().catch(()=>{});audioContext=null;}}
  function createNoise(ctx,type){const length=ctx.sampleRate*4;const buffer=ctx.createBuffer(1,length,ctx.sampleRate);const data=buffer.getChannelData(0);let last=0;for(let i=0;i<length;i++){const white=Math.random()*2-1;if(type==='brown'){last=(last+0.02*white)/1.02;data[i]=last*3.5;}else if(type==='pink'){last=.96*last+.04*white;data[i]=last*2.2;}else data[i]=white*.65;}const source=ctx.createBufferSource();source.buffer=buffer;source.loop=true;return source;}
  async function startAmbient(){
    stopAmbient();const Ctx=window.AudioContext||window.webkitAudioContext;if(!Ctx){$('calmHint').textContent='เบราว์เซอร์นี้ไม่รองรับการสร้างเสียง แต่คุณยังใช้ตัวจับเวลาได้';return;}
    audioContext=new Ctx();await audioContext.resume();const ctx=audioContext;const master=ctx.createGain();audioMasterGain=master;master.gain.value=Math.pow(Number($('calmVolume').value)/100,1.15)*.95;const limiter=ctx.createDynamicsCompressor();limiter.threshold.value=-16;limiter.knee.value=18;limiter.ratio.value=6;limiter.attack.value=.004;limiter.release.value=.18;master.connect(limiter);limiter.connect(ctx.destination);audioNodes.push(master,limiter);
    const type=$('calmSound').value;
    if(type==='instrument'){
      const notes=[130.81,164.81,196,220];notes.forEach((freq,i)=>{const osc=ctx.createOscillator(),gain=ctx.createGain();osc.type='sine';osc.frequency.value=freq;gain.gain.value=.11;osc.connect(gain);gain.connect(master);osc.start();audioNodes.push(osc,gain);});
      const lfo=ctx.createOscillator(),depth=ctx.createGain();lfo.frequency.value=.08;depth.gain.value=.028;lfo.connect(depth);depth.connect(master.gain);lfo.start();audioNodes.push(lfo,depth);
    }else{
      const source=createNoise(ctx,type==='brown'?'brown':'pink');const filter=ctx.createBiquadFilter();const gain=ctx.createGain();
      if(type==='rain'){filter.type='highpass';filter.frequency.value=620;gain.gain.value=.62;}
      else if(type==='ocean'){filter.type='lowpass';filter.frequency.value=480;gain.gain.value=.9;}
      else if(type==='forest'){filter.type='bandpass';filter.frequency.value=1800;filter.Q.value=.55;gain.gain.value=.48;}
      else if(type==='night'){filter.type='lowpass';filter.frequency.value=700;gain.gain.value=.42;}
      else {filter.type='lowpass';filter.frequency.value=250;gain.gain.value=.9;}
      source.connect(filter);filter.connect(gain);gain.connect(master);source.start();audioNodes.push(source,filter,gain);
      if(type==='ocean'||type==='night'){const lfo=ctx.createOscillator(),depth=ctx.createGain();lfo.frequency.value=type==='ocean'?.10:.035;depth.gain.value=.12;lfo.connect(depth);depth.connect(gain.gain);lfo.start();audioNodes.push(lfo,depth);}
      if(type==='forest'){[880,1174,988].forEach((freq,i)=>{const osc=ctx.createOscillator(),g=ctx.createGain();osc.type='sine';osc.frequency.value=freq;g.gain.value=.018;osc.connect(g);g.connect(master);osc.start();audioNodes.push(osc,g);});}
    }
  }
  function drawCalmClock(s){const n=Math.max(0,Math.ceil(s));$('calmClock').textContent=`${String(Math.floor(n/60)).padStart(2,'0')}:${String(n%60).padStart(2,'0')}`;$('calmProgress').style.width=`${calmTotal?100*(calmTotal-n)/calmTotal:0}%`;}
  $('calmVolume').addEventListener('input',()=>{$('volumeLabel').textContent=$('calmVolume').value+'%';if(audioContext&&audioMasterGain)audioMasterGain.gain.setTargetAtTime(Math.pow(Number($('calmVolume').value)/100,1.15)*.95,audioContext.currentTime,.18);});
  $('calmStart').addEventListener('click',async()=>{
    if(calmTimer){return;}const mins=minuteValue('calmMinutes','calmCustom');calmSessionId=await startRewardSession('calm',mins);calmTotal=mins*60;calmRemain=calmTotal;calmDeadline=Date.now()+calmTotal*1000;drawCalmClock(calmRemain);$('calmStatus').textContent='กำลังพัก';$('calmStart').disabled=true;$('calmHint').textContent='ปล่อยไหล่ให้สบาย หายใจตามจังหวะของตัวเอง';
    try{await startAmbient();}catch{$('calmHint').textContent='เริ่มเสียงไม่ได้ แต่ตัวจับเวลายังทำงานได้';}
    calmTimer=setInterval(()=>{calmRemain=Math.max(0,Math.ceil((calmDeadline-Date.now())/1000));drawCalmClock(calmRemain);if(calmRemain<=0){clearInterval(calmTimer);calmTimer=null;stopAmbient();$('calmStatus').textContent='พักครบแล้ว';$('calmHint').textContent='ขอบคุณที่ให้เวลาตัวเองได้พัก';$('calmStart').disabled=false;logActivity('calm','พักใจพร้อมเสียงบรรยากาศ',`${mins} นาที`);const completedSessionId=calmSessionId;calmSessionId=null;completeRewardSession(completedSessionId);}},250);
  });
  $('calmStop').addEventListener('click',()=>{if(calmTimer){clearInterval(calmTimer);calmTimer=null;}cancelRewardSession(calmSessionId);calmSessionId=null;stopAmbient();$('calmStart').disabled=false;$('calmStatus').textContent='หยุดพักแล้ว';$('calmHint').textContent='คุณกลับมาเริ่มใหม่เมื่อพร้อมได้เสมอ';});

  // ---------- Shared online leaderboard + server-verified star game ----------
  let gameSet=[],gameIndex=0,gameCorrect=0,gameRoundStars=0,gameAnswered=false,gameRoundId=null,gameAnswerBusy=false,gameAudioContext=null,gameAudioNodes=[];
  const gameSubjectNames={all:'คละทุกหมวด',math:'คณิตศาสตร์',science:'วิทยาศาสตร์',english:'ภาษาอังกฤษ',thai:'ภาษาไทย',social:'สังคมศึกษา',iq:'เชาวน์ปัญญา'};
  const gameLevelNames={primary:'ประถมศึกษา',secondary:'มัธยมศึกษา',university:'มหาวิทยาลัย'};
  const gameDifficultyNames={all:'คละระดับ',easy:'พื้นฐาน',medium:'ปานกลาง',hard:'ท้าทาย'};
  function updateOnlineBadge(connected){
    serverOnline=connected;
    const badge=$('onlineBadge');
    if(!badge)return;
    badge.classList.toggle('connected',connected);
    badge.classList.toggle('disconnected',!connected);
    badge.innerHTML=connected?'<i></i> ออนไลน์':'<i></i> ออฟไลน์';
  }
  function updateLeaderboardLiveStatus(connected,label){
    realtimeConnected=connected;
    const status=$('leaderboardStatus');
    if(status)status.textContent=label;
    const pill=document.querySelector('.leaderboard-heading .live-pill');
    if(pill){
      pill.classList.toggle('live-connected',connected);
      pill.classList.toggle('live-disconnected',!connected);
      pill.title=connected?'รับการเปลี่ยนแปลงคะแนนทันที':'กำลังใช้การรีเฟรชสำรอง';
      pill.innerHTML=connected?'<i></i> REALTIME':'<i></i> กำลังเชื่อมต่อ';
    }
  }
  function scheduleRealtimeLeaderboardRefresh(){
    if(realtimeRefreshTimer)clearTimeout(realtimeRefreshTimer);
    realtimeRefreshTimer=setTimeout(()=>{
      realtimeRefreshTimer=null;
      if(document.visibilityState==='visible')renderLeaderboard({announce:true});
    },450);
  }
  function startLeaderboardRealtime(){
    if(!SUPABASE_URL||!SUPABASE_KEY||!window.supabase?.createClient){
      updateLeaderboardLiveStatus(false,'Realtime ยังไม่พร้อม · ใช้การรีเฟรชสำรองทุก 60 วินาที');
      return;
    }
    try{
      if(liveStream&&realtimeClient){realtimeClient.removeChannel(liveStream).catch(()=>{});liveStream=null;}
      realtimeClient=window.supabase.createClient(SUPABASE_URL,SUPABASE_KEY,{
        auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false},
        realtime:{params:{eventsPerSecond:5}}
      });
      liveStream=realtimeClient.channel('solomon-leaderboard-live')
        .on('postgres_changes',{event:'*',schema:'public',table:'profiles'},()=>{
          scheduleRealtimeLeaderboardRefresh();
        })
        .subscribe((state)=>{
          if(state==='SUBSCRIBED'){
            updateLeaderboardLiveStatus(true,'เชื่อมต่อเรียลไทม์แล้ว · อันดับจะเปลี่ยนทันทีเมื่อมีคะแนนใหม่');
            renderLeaderboard();
          }else if(state==='CHANNEL_ERROR'||state==='TIMED_OUT'||state==='CLOSED'){
            updateLeaderboardLiveStatus(false,'Realtime ขัดข้อง · ใช้การรีเฟรชสำรองทุก 60 วินาที');
          }
        });
    }catch(error){
      console.warn('Leaderboard realtime unavailable',error);
      updateLeaderboardLiveStatus(false,'Realtime ยังไม่พร้อม · ใช้การรีเฟรชสำรองทุก 60 วินาที');
    }
  }
  updateOnlineBadge(true);
  renderLeaderboard();
  startLeaderboardRealtime();


  async function startGameMusic(){
    if(!$('gameMusicToggle').checked||gameAudioContext)return;
    const Ctx=window.AudioContext||window.webkitAudioContext;if(!Ctx)return;
    gameAudioContext=new Ctx();await gameAudioContext.resume();
    const master=gameAudioContext.createGain();master.gain.value=.12;master.connect(gameAudioContext.destination);gameAudioNodes.push(master);
    const notes=[130.81,164.81,196,220,261.63];
    notes.forEach((freq,i)=>{const osc=gameAudioContext.createOscillator(),gain=gameAudioContext.createGain();osc.type='sine';osc.frequency.value=freq;gain.gain.value=i===0?.12:.045;osc.connect(gain);gain.connect(master);osc.start();gameAudioNodes.push(osc,gain);});
    const lfo=gameAudioContext.createOscillator(),depth=gameAudioContext.createGain();lfo.frequency.value=.08;depth.gain.value=.008;lfo.connect(depth);depth.connect(master.gain);lfo.start();gameAudioNodes.push(lfo,depth);
  }
  function stopGameMusic(){gameAudioNodes.forEach(n=>{try{if(n.stop)n.stop();if(n.disconnect)n.disconnect();}catch{}});gameAudioNodes=[];if(gameAudioContext){gameAudioContext.close().catch(()=>{});gameAudioContext=null;}}
  $('gameMusicToggle').addEventListener('change',()=>{if(!$('gameBegin').disabled&&gameSet.length===0){stopGameMusic();return;}if($('gameMusicToggle').checked)startGameMusic().catch(()=>{});else stopGameMusic();});
  function shuffle(arr){const copy=[...arr];for(let i=copy.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[copy[i],copy[j]]=[copy[j],copy[i]];}return copy;}
  function availableGameQuestions(){
    if(typeof questionBank==='undefined')return [];
    const level=$('gameLevel').value,subject=$('gameSubject').value,difficulty=$('gameDifficulty').value;
    return questionBank.filter(q=>q.level===level&&(subject==='all'||q.subject===subject)&&(difficulty==='all'||q.difficulty===difficulty));
  }
  function updateGameAvailability(){
    const pool=availableGameQuestions(),requested=Number($('gameRoundLength').value||5),amount=Math.min(requested,pool.length);
    $('gamePoolSummary').textContent=pool.length?`มีโจทย์ ${pool.length} ข้อในชุดนี้ · เริ่มเล่นได้ ${amount} ข้อต่อรอบ`:'ยังไม่มีโจทย์ในตัวเลือกนี้ ลองเปลี่ยนหมวดหรือระดับความท้าทาย';
    $('gameBegin').disabled=pool.length===0||(gameSet.length>0&&$('gameBegin').dataset.playing==='true');
    $('gameBegin').textContent=pool.length?`เริ่มเล่น ${amount} ข้อ →`:'ยังไม่มีโจทย์';
    $('gameQuestionCount').textContent=`${amount} ข้อต่อรอบ`;
  }
  ['gameLevel','gameSubject','gameDifficulty','gameRoundLength'].forEach(id=>$(id).addEventListener('change',()=>{if(gameSet.length&&$('gameBegin').dataset.playing==='true')return;updateGameAvailability();}));
  function renderGameStats(){
    $('gameStars').textContent=`${data.stars} ⭐`;$('gameBestStreak').textContent=data.bestStreak;$('gameCurrentStreak').textContent=data.currentStreak;$('gameTotal').textContent=data.games;
    renderBadges();
  }
  const badgeDefs=[['first','🌟','ดาวแรก','สะสมดาวอย่างน้อย 1 ดวง',()=>data.stars>=1],['game10','🎮','นักลองสนาม','เล่นครบ 10 ตา',()=>data.games>=10],['game100','🏆','ตำนาน 100 ตา','เล่นครบ 100 ตา',()=>data.games>=100],['star100','💫','ดาวร้อยดวง','สะสมครบ 100 ดาว',()=>data.stars>=100],['star1000','🌌','จักรวาลดาว','สะสมครบ 1,000 ดาว',()=>data.stars>=1000],['streak5','🔥','ไฟติด 5','ตอบถูกต่อเนื่อง 5 ข้อ',()=>data.bestStreak>=5],['streak10','⚡','เหนือชั้น 10','ตอบถูกต่อเนื่อง 10 ข้อ',()=>data.bestStreak>=10],['quiz10','📖','นักฝึกฝน','ทำข้อสอบครบ 10 ครั้ง',()=>data.quizRuns>=10],['focus300','🎯','ใจจดจ่อ','โฟกัสสะสม 300 นาที',()=>data.logs.filter(x=>x.type==='focus').reduce((s,x)=>s+(x.minutes||0),0)>=300]];
  function checkBadges(){const unlocked=[];badgeDefs.forEach(([id,icon,name,desc,test])=>{if(test()&&!data.badges.includes(id)){data.badges.push(id);unlocked.push(name);}});if(unlocked.length)alert(`ปลดล็อกตราใหม่: ${unlocked.join(' · ')}`);}
  function renderBadges(){$('badgeGrid').replaceChildren();badgeDefs.forEach(([id,icon,name,desc,test])=>{const unlocked=data.badges.includes(id)||test();const el=document.createElement('div');el.className='badge-item'+(unlocked?'':' locked');const em=document.createElement('span');em.className='badge-icon';em.textContent=icon;const n=document.createElement('strong');n.className='small';n.textContent=name;const d=document.createElement('p');d.className='small muted';d.textContent=desc;el.append(em,n,d);$('badgeGrid').appendChild(el);});}

  function renderLeaderboardRows(entries){
    const box=$('leaderboard');box.replaceChildren();
    if(!entries||!entries.length){
      const empty=document.createElement('p');empty.className='small muted';empty.textContent='ยังไม่มีคะแนนในช่วงเวลานี้ เริ่มเล่นเกมดาวเพื่อเป็นผู้เล่นคนแรกได้เลย';box.appendChild(empty);return;
    }
    const sorted=[...entries].sort((a,b)=>Number(a.rank)-Number(b.rank));
    const topThree=sorted.filter(item=>Number(item.rank)>=1&&Number(item.rank)<=3);
    if(topThree.length){
      const podium=document.createElement('section');podium.className='rank-podium';podium.setAttribute('aria-label','อันดับ 1 ถึง 3');
      const order=[2,1,3];
      order.forEach(place=>{
        const item=topThree.find(entry=>Number(entry.rank)===place);if(!item)return;
        const card=document.createElement('article');card.className=`rank-podium-card rank-place-${place}`;
        const medal=document.createElement('div');medal.className='rank-podium-medal';medal.textContent=['🥇','🥈','🥉'][place-1];
        const label=document.createElement('span');label.className='rank-podium-label';label.textContent=place===1?'อันดับ 1':place===2?'อันดับ 2':'อันดับ 3';
        const name=document.createElement('strong');name.className='rank-podium-name';name.textContent=item.name+(item.isMe?' · คุณ':'');
        const score=document.createElement('span');score.className='rank-podium-score';score.textContent=`${Number(item.points).toLocaleString('th-TH')} EXP`;
        const level=document.createElement('span');level.className='rank-podium-level';level.textContent=`LV. ${Number(item.level)||1}`;
        card.append(medal,label,name,score,level);podium.appendChild(card);
      });
      box.appendChild(podium);
    }
    const list=sorted.filter(item=>Number(item.rank)>3).slice(0,17);
    list.forEach(item=>{
      const row=document.createElement('div');row.className='rank-row'+(item.isMe?' is-me':'');
      const rank=document.createElement('strong');rank.textContent=String(item.rank).padStart(2,'0');
      const name=document.createElement('span');name.className='rank-name';name.textContent=item.name+(item.isMe?' · คุณ':'');
      const score=document.createElement('strong');score.className='rank-score';score.textContent=`${Number(item.points).toLocaleString('th-TH')} EXP · LV.${Number(item.level)||1}`;
      row.append(rank,name,score);box.appendChild(row);
    });
  }
  function showRankNotice(message){
    const notice=$('rankNotice');
    notice.textContent=message;
    notice.classList.remove('hidden');
    if(rankNoticeTimer)clearTimeout(rankNoticeTimer);
    rankNoticeTimer=setTimeout(()=>notice.classList.add('hidden'),7000);
  }
  async function renderLeaderboard({announce=false}={}){
    try{
      const result=await leaderboardRequest(leaderboardPeriod);
      renderLeaderboardRows(result.entries);
      const currentIds=new Set((result.entries||[]).map(item=>String(item.userId||item.id||'')).filter(Boolean));
      if(announce&&lastLeaderboardSnapshot.period===leaderboardPeriod){
        const newcomers=(result.entries||[]).filter(item=>{
          const id=String(item.userId||item.id||'');
          return id&&!lastLeaderboardSnapshot.ids.has(id);
        });
        if(newcomers.length){
          const entrant=newcomers[0];
          showRankNotice(`🎉 ${entrant.name||'ผู้เล่นใหม่'} เข้าสู่ตารางอันดับแล้ว · อันดับ ${entrant.rank}`);
        }
      }
      lastLeaderboardSnapshot={period:leaderboardPeriod,ids:currentIds};
      const me=$('myRank');
      if(result.me && result.me.points>0){me.innerHTML='';const label=document.createElement('span');label.className='small muted';label.textContent=leaderboardPeriod==='weekly'?'อันดับรายสัปดาห์ของคุณ':'อันดับตลอดกาลของคุณ';const value=document.createElement('strong');value.textContent=`อันดับ ${result.me.rank} · ${Number(result.me.points).toLocaleString('th-TH')} EXP`;me.append(label,value);}
      else {me.innerHTML='';const label=document.createElement('span');label.className='small muted';label.textContent='อันดับของคุณ';const value=document.createElement('strong');value.textContent=currentUser?'ยังไม่มีคะแนน':'เข้าสู่ระบบเพื่อดูอันดับ';me.append(label,value);}
      const currentRank=result.me&&result.me.points>0?Number(result.me.rank):null;
      const currentPoints=result.me?Number(result.me.points):0;
      if(announce&&currentUser&&lastRankSnapshot.period===leaderboardPeriod){
        if(lastRankSnapshot.rank!==null&&currentRank!==null&&currentRank<lastRankSnapshot.rank){
          showRankNotice(`🎉 ยินดีด้วย! อันดับของคุณขยับขึ้นจาก ${lastRankSnapshot.rank} เป็น ${currentRank}`);
        }else if(lastRankSnapshot.rank!==null&&currentRank!==null&&currentRank>lastRankSnapshot.rank){
          showRankNotice(`อันดับมีการเปลี่ยนแปลง ตอนนี้คุณอยู่อันดับ ${currentRank} · สู้ต่อได้เลย`);
        }else if(currentPoints>Number(lastRankSnapshot.points||0)){
          showRankNotice(`✨ EXP ของคุณเพิ่มขึ้นเป็น ${currentPoints.toLocaleString('th-TH')} · อันดับ ${currentRank||'—'}`);
        }else if(lastRankSnapshot.rank===null&&currentRank!==null){
          showRankNotice(`⭐ คุณเข้าสู่ตารางอันดับแล้ว · อันดับ ${currentRank}`);
        }
      }
      lastRankSnapshot={period:leaderboardPeriod,rank:currentRank,points:currentPoints};
      $('leaderboardStatus').textContent=`ผู้เล่นที่มีคะแนน ${result.totalPlayers.toLocaleString('th-TH')} คน · ${realtimeConnected?'LIVE ทันที':'รีเฟรชสำรอง'} · อัปเดต ${new Date(result.updatedAt).toLocaleTimeString('th-TH',{hour:'2-digit',minute:'2-digit',second:'2-digit'})}`;
    }catch(error){
      $('leaderboardStatus').textContent=`โหลดอันดับไม่สำเร็จ: ${error.message||'กรุณาตรวจสอบการ Deploy solomon-leaderboard และ Migration 007'}`;
      $('leaderboard').innerHTML='<p class="small muted">ระบบจัดอันดับแยกจากเกมดาว หากเพิ่ง Deploy กรุณารีเฟรชหน้าเว็บอีกครั้ง</p>';
    }
  }
  document.querySelectorAll('[data-rank-period]').forEach(button=>button.addEventListener('click',()=>{
    leaderboardPeriod=button.dataset.rankPeriod;
    document.querySelectorAll('[data-rank-period]').forEach(b=>{const active=b===button;b.classList.toggle('active',active);b.setAttribute('aria-pressed',String(active));});
    renderLeaderboard();
  }));

  function showGameQuestion(){
    const q=gameSet[gameIndex];gameAnswered=false;
    $('gameProgressLabel').textContent=`ข้อ ${gameIndex+1} / ${gameSet.length}`;
    $('gameQuestionCount').textContent=`ถูก ${gameCorrect} ข้อ · ดาวรอบนี้ ${gameRoundStars} ⭐`;
    $('gameQuestion').textContent=q.q;$('gameAnswers').replaceChildren();
    shuffle(q.opts.map((label,index)=>({label,index}))).forEach(option=>{
      const label=document.createElement('label');label.className='question-option game-answer';
      const radio=document.createElement('input');radio.type='radio';radio.name='gameAnswer';radio.value=String(option.index);
      const text=document.createElement('span');text.textContent=option.label;label.append(radio,text);$('gameAnswers').appendChild(label);
    });
    $('gameFeedback').textContent='เลือกคำตอบที่คิดว่าถูก แล้วกดตรวจคำตอบ';$('gameNext').classList.remove('hidden');$('gameNext').textContent='ตรวจคำตอบ';
  }
  function applyEquippedCosmetics(profile={}){
    const title=String(profile.equippedTitle??profile.equipped_title??'นักเดินทางหน้าใหม่').trim()||'นักเดินทางหน้าใหม่';
    const decoration=String(profile.equippedDecoration??profile.equipped_decoration??'').trim();
    if($('activeTitleBadge'))$('activeTitleBadge').textContent='🏷️ '+title;
    if(decoration)document.body.dataset.shopDecoration=decoration;
    else delete document.body.dataset.shopDecoration;
  }
  function applyServerStats(stats){
    if(!stats)return;
    applyEquippedCosmetics(stats);
    data.stars=Number(stats.totalStars??stats.total_stars??stats.stars??data.stars)||0;
    data.currentStreak=Number(stats.currentStreak??stats.current_streak??data.currentStreak)||0;
    data.bestStreak=Number(stats.bestStreak??stats.best_streak??data.bestStreak)||0;
    data.games=Number(stats.games??stats.total_games??data.games)||0;data.rankingScore=data.stars;
    if(stats.totalXp!==undefined||stats.total_xp!==undefined||stats.totalCoins!==undefined||stats.total_coins!==undefined)applyGamificationStats(stats);
    writeJSON(userDataKey(),data);renderDashboard();renderGameStats();
  }
  $('gameBegin').addEventListener('click',async()=>{
    if(!currentUser){showAuthMode('login');$('authMessage').textContent='เข้าสู่ระบบหรือสร้างบัญชีก่อน เพื่อบันทึกดาวบนอันดับออนไลน์';$('authModal').showModal();return;}
    if(!serverOnline){$('gameFeedback').textContent='ยังเชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณารีเฟรชหน้าเว็บหรือลองใหม่';return;}
    const selection={level:$('gameLevel').value,subject:$('gameSubject').value,difficulty:$('gameDifficulty').value,count:Number($('gameRoundLength').value||5)};
    $('gameBegin').disabled=true;$('gameFeedback').textContent='กำลังขอชุดโจทย์จากเซิร์ฟเวอร์…';
    try{
      const result=await apiRequest('/api/game/start',{method:'POST',body:selection});
      gameRoundId=result.roundId;gameSet=result.questions;gameIndex=0;gameCorrect=0;gameRoundStars=0;gameAnswered=false;gameAnswerBusy=false;
      $('gameBegin').dataset.playing='true';$('gameQuestion').classList.remove('game-result-title');
      if($('gameMusicToggle').checked){try{await startGameMusic();}catch{}}
      showGameQuestion();
    }catch(error){const hint=error.payload?.hint||((error.payload?.code==="QUESTION_BANK_EMPTY")?"กรุณารันไฟล์ supabase/migrations/002_seed_questions.sql ใน Supabase SQL Editor": "");$('gameFeedback').textContent=[error.message||'เริ่มเกมไม่สำเร็จ',hint].filter(Boolean).join(' · ');$('gameBegin').disabled=false;updateGameAvailability();}
  });
  $('gameNext').addEventListener('click',async()=>{
    if(gameAnswerBusy)return;
    if(!gameAnswered){
      const selected=document.querySelector('input[name="gameAnswer"]:checked');if(!selected){$('gameFeedback').textContent='เลือกคำตอบก่อนนะ';return;}
      const q=gameSet[gameIndex];gameAnswerBusy=true;$('gameNext').disabled=true;$('gameFeedback').textContent='กำลังตรวจคำตอบ…';
      try{
        const result=await apiRequest(`/api/game/${encodeURIComponent(gameRoundId)}/answer`,{method:'POST',body:{questionId:q.id,choiceIndex:Number(selected.value)}});
        gameAnswered=true;if(result.correct)gameCorrect++;gameRoundStars+=result.starsEarned;data.currentStreak=result.streak;if(result.stats)applyServerStats(result.stats);
        if(result.xpEarned||result.coinsEarned)showRewardToast({xp:result.xpEarned||0,coins:result.coinsEarned||0,message:'⭐ ตอบถูก รับรางวัลทันที'});
        document.querySelectorAll('input[name="gameAnswer"]').forEach(r=>{r.disabled=true;r.closest('.question-option').classList.toggle('answer-correct',Number(r.value)===result.correctIndex);r.closest('.question-option').classList.toggle('answer-wrong',r.checked&&!result.correct);});
        const bonus=result.starsEarned?` · +${result.starsEarned} ดาว${result.starsEarned>({easy:1,medium:2,hard:3}[q.difficulty]||2)?' รวมโบนัสสตรีกแล้ว':''}`:'';
        $('gameFeedback').textContent=`${result.correct?'ถูกต้อง!':'ยังไม่ถูก'}${bonus} · คำตอบ: ${result.correctAnswer} · ${result.explanation}${result.correct?'': ' · สตรีกเริ่มนับใหม่ ดาวเดิมไม่หาย'}`;
        $('gameQuestionCount').textContent=`ถูก ${gameCorrect} ข้อ · ดาวรอบนี้ ${gameRoundStars} ⭐`;
        $('gameNext').textContent=gameIndex===gameSet.length-1?'สรุปผลและบันทึกคะแนน':'ข้อต่อไป';
        $('gameCurrentStreak').textContent=result.streak;
      }catch(error){$('gameFeedback').textContent=error.message||'ตรวจคำตอบไม่สำเร็จ กรุณาลองอีกครั้ง';}
      finally{gameAnswerBusy=false;$('gameNext').disabled=false;}
      return;
    }
    if(gameIndex<gameSet.length-1){gameIndex++;showGameQuestion();return;}
    gameAnswerBusy=true;$('gameNext').disabled=true;$('gameFeedback').textContent='กำลังบันทึกคะแนนขึ้นอันดับออนไลน์…';
    try{
      const result=await apiRequest(`/api/game/${encodeURIComponent(gameRoundId)}/finish`,{method:'POST',body:{}});
      applyServerStats(result.stats);checkBadges();stopGameMusic();showRewardToast({xp:result.xpEarned||0,coins:result.coinsEarned||0,stars:result.starsEarned||0,message:'🏁 จบเกมดาว รับรางวัลเข้ากระเป๋าแล้ว'});
      const total=result.total,correct=result.correct,won=result.won;
      logActivity('game','เล่นเกมดาว',`${correct}/${total} ข้อถูก · +${result.starsEarned} ดาว · ${gameLevelNames[$('gameLevel').value]} · ${gameSubjectNames[$('gameSubject').value]}`);
      $('gameProgressLabel').textContent='สรุปผลรอบ';$('gameQuestion').textContent=`จบรอบแล้ว ${correct}/${total} ข้อ ${won?'ยอดเยี่ยม! 🎉':'ขอบคุณที่ฝึกฝน 🌱'}`;$('gameQuestion').classList.add('game-result-title');$('gameAnswers').replaceChildren();
      $('gameFeedback').textContent=`ได้รับ ${result.starsEarned} ดาว · +${result.xpEarned||0} EXP · +${result.coinsEarned||0} เหรียญ · อันดับรีเฟรชทุก 15 วินาที`;
      $('gameNext').classList.add('hidden');gameSet=[];gameRoundId=null;$('gameBegin').dataset.playing='false';updateGameAvailability();renderLeaderboard();refreshDailyPanel();
    }catch(error){$('gameFeedback').textContent=error.message||'บันทึกคะแนนไม่สำเร็จ กรุณาลองใหม่';}
    finally{gameAnswerBusy=false;$('gameNext').disabled=false;}
  });

  // ---------- Exam question bank: curriculum-style practice questions ----------
  const Q=(level,subject,q,opts,answer,why,difficulty=null)=>({level,subject,q,opts,answer,why,difficulty:difficulty||(level==='primary'?'easy':level==='secondary'?'medium':'hard')});
  const questionBank=[
    Q('primary','math','48 ÷ 6 มีค่าเท่าใด?',['6','7','8','9'],2,'เพราะ 6 × 8 = 48 ดังนั้น 48 ÷ 6 = 8'),
    Q('primary','math','แม่ค้ามีส้ม 5 ถุง ถุงละ 4 ผล มีส้มทั้งหมดกี่ผล?',['9','15','20','25'],2,'นำจำนวนถุงคูณจำนวนส้มต่อถุง คือ 5 × 4 = 20'),
    Q('primary','math','เศษส่วนใดมีค่าเท่ากับ 1/2?',['2/3','2/4','3/5','1/3'],1,'2/4 ย่อส่วนโดยหารทั้งเศษและส่วนด้วย 2 ได้ 1/2'),
    Q('primary','math','รูปสี่เหลี่ยมผืนผ้ากว้าง 4 ซม. ยาว 7 ซม. มีพื้นที่เท่าใด?',['11 ตร.ซม.','22 ตร.ซม.','28 ตร.ซม.','32 ตร.ซม.'],2,'พื้นที่สี่เหลี่ยมผืนผ้า = กว้าง × ยาว = 4 × 7 = 28'),
    Q('primary','science','พืชใช้ส่วนใดดูดน้ำและแร่ธาตุจากดินเป็นหลัก?',['ใบ','ดอก','ราก','ผล'],2,'รากช่วยดูดน้ำและแร่ธาตุจากดินและยึดพืชไว้กับพื้น'),
    Q('primary','science','น้ำเปลี่ยนจากของเหลวเป็นไอเรียกว่าอะไร?',['การควบแน่น','การระเหย','การแข็งตัว','การหลอมเหลว'],1,'การระเหยคือการเปลี่ยนสถานะจากของเหลวเป็นแก๊ส'),
    Q('primary','science','สัตว์ชนิดใดจัดเป็นสัตว์มีกระดูกสันหลัง?',['ไส้เดือน','แมงกะพรุน','ปลา','หอยทาก'],2,'ปลามีกระดูกสันหลัง ส่วนตัวเลือกอื่นไม่มีกระดูกสันหลัง'),
    Q('primary','science','แหล่งพลังงานหลักที่ทำให้โลกได้รับความร้อนและแสงคืออะไร?',['ดวงจันทร์','ดวงอาทิตย์','ดาวอังคาร','เมฆ'],1,'ดวงอาทิตย์เป็นแหล่งพลังงานสำคัญของโลก'),
    Q('primary','thai','ข้อใดเป็นคำควบกล้ำแท้?',['จริง','ทราย','กล้วย','สร้าง'],2,'กล้วย มีพยัญชนะต้นควบกล้ำ ก และ ล ออกเสียงควบกัน'),
    Q('primary','thai','คำว่า “รวดเร็ว” มีความหมายใกล้เคียงกับข้อใด?',['เชื่องช้า','ว่องไว','เงียบสงบ','หนักแน่น'],1,'รวดเร็วหมายถึงเร็วหรือว่องไว'),
    Q('primary','thai','ประโยคใดเป็นประโยคคำถาม?',['วันนี้อากาศดี','โปรดปิดประตู','เธอชื่ออะไร','ฉันอ่านหนังสือ'],2,'ประโยค “เธอชื่ออะไร” ใช้ถามเพื่อขอข้อมูล'),
    Q('primary','thai','ข้อใดสะกดถูกต้อง?',['อนุญาติ','อนุญาต','อนุญาติ์','อนุญาด'],1,'คำที่ถูกต้องคือ “อนุญาต” ไม่มีสระอิท้ายคำ'),
    Q('primary','english','What is the plural of “child”?',['childs','childes','children','childrens'],2,'Child เป็นคำนามไม่ปกติ รูปพหูพจน์คือ children'),
    Q('primary','english','Choose the correct sentence.',['She go to school.','She goes to school.','She going school.','She gone to school.'],1,'ประธานเอกพจน์บุรุษที่ 3 ใช้ goes ใน Present Simple'),
    Q('primary','english','What is the opposite of “hot”?',['warm','cold','tall','fast'],1,'คำตรงข้ามของ hot คือ cold'),
    Q('primary','english','“ฉันกำลังอ่านหนังสือ” ตรงกับข้อใด?',['I read a book yesterday.','I am reading a book.','I will read a book.','I reads a book.'],1,'กำลังทำอยู่ใช้ Present Continuous: am reading'),
    Q('primary','social','วันสำคัญที่ระลึกถึงการก่อตั้งอาเซียนคือวันที่เท่าใด?',['8 สิงหาคม','5 ธันวาคม','12 สิงหาคม','1 มกราคม'],0,'อาเซียนก่อตั้งเมื่อวันที่ 8 สิงหาคม ค.ศ. 1967'),
    Q('primary','social','ข้อใดเป็นการใช้ทรัพยากรอย่างคุ้มค่า?',['เปิดไฟทิ้งไว้','ใช้กระดาษสองหน้า','เปิดน้ำทิ้งไว้','ทิ้งขยะลงแม่น้ำ'],1,'ใช้กระดาษทั้งสองหน้าช่วยลดการใช้ทรัพยากร'),
    Q('primary','social','ทิศที่ดวงอาทิตย์ขึ้นโดยทั่วไปคือทิศใด?',['เหนือ','ใต้','ตะวันออก','ตะวันตก'],2,'โลกหมุนจากตะวันตกไปตะวันออก ทำให้เห็นดวงอาทิตย์ขึ้นทางทิศตะวันออก'),
    Q('primary','social','ถ้าพบเห็นอุบัติเหตุบนถนน ควรทำอย่างไรเป็นอันดับแรก?',['ถ่ายภาพลงสื่อ','ช่วยในสิ่งที่ปลอดภัยและแจ้งผู้ใหญ่หรือหน่วยฉุกเฉิน','ยืนขวางถนน','เดินจากไปโดยไม่บอกใคร'],1,'ควรคำนึงถึงความปลอดภัยและแจ้งผู้ที่สามารถช่วยเหลือได้'),
    Q('secondary','math','แก้สมการ 3x − 7 = 11 ค่า x เท่ากับเท่าใด?',['4','5','6','7'],2,'บวก 7 ทั้งสองข้างได้ 3x = 18 แล้วหาร 3 ได้ x = 6'),
    Q('secondary','math','ถ้า f(x)=2x²−3 เมื่อ x=−2 จะได้เท่าใด?',['1','5','8','11'],1,'แทนค่าได้ 2(−2)²−3 = 8−3 = 5'),
    Q('secondary','math','สามเหลี่ยมมุมฉากมีด้านประกอบมุมฉากยาว 6 และ 8 หน่วย ด้านตรงข้ามมุมฉากยาวเท่าใด?',['9','10','12','14'],1,'ทฤษฎีพีทาโกรัส c²=6²+8²=100 ดังนั้น c=10'),
    Q('secondary','math','ค่าเฉลี่ยของ 4, 7, 9 และ 12 เท่ากับเท่าใด?',['7','8','9','10'],1,'ผลรวม 32 หารด้วยข้อมูล 4 จำนวน ได้ 8'),
    Q('secondary','science','ออร์แกเนลล์ใดเป็นแหล่งสร้างพลังงาน ATP ในเซลล์เป็นหลัก?',['ไรโบโซม','ไมโทคอนเดรีย','กอลจิบอดี','นิวเคลียส'],1,'ไมโทคอนเดรียเป็นบริเวณสำคัญของกระบวนการหายใจระดับเซลล์'),
    Q('secondary','science','สารละลายที่มีค่า pH = 3 มีสมบัติอย่างไร?',['เป็นกรด','เป็นกลาง','เป็นเบส','ระบุไม่ได้'],0,'ค่า pH ต่ำกว่า 7 จัดเป็นกรด'),
    Q('secondary','science','กฎการเคลื่อนที่ข้อที่ 3 ของนิวตันกล่าวถึงสิ่งใด?',['ความเฉื่อย','แรงลัพธ์เท่ากับมวลคูณความเร่ง','แรงกิริยาและแรงปฏิกิริยา','พลังงานคงที่'],2,'แรงกิริยาและแรงปฏิกิริยามีขนาดเท่ากันแต่ทิศตรงข้ามและกระทำต่อคนละวัตถุ'),
    Q('secondary','science','กระบวนการใดเปลี่ยนพลังงานแสงเป็นพลังงานเคมีในพืช?',['การหายใจ','การสังเคราะห์ด้วยแสง','การคายน้ำ','การย่อยอาหาร'],1,'การสังเคราะห์ด้วยแสงใช้พลังงานแสงสร้างสารอินทรีย์'),
    Q('secondary','thai','ข้อใดเป็นประโยคความซ้อน?',['ฝนตกและลมแรง','ฉันอ่านหนังสือ','คนที่ขยันย่อมมีโอกาสสำเร็จ','เขามาแล้วกลับบ้าน'],2,'มีอนุประโยค “ที่ขยัน” ขยายคำนาม “คน”'),
    Q('secondary','thai','คำว่า “วิจารณญาณ” หมายถึงข้อใด?',['การคาดเดาโดยไม่มีเหตุผล','การคิดไตร่ตรองอย่างมีเหตุผล','การจดจำข้อมูลทั้งหมด','การตัดสินตามผู้อื่น'],1,'วิจารณญาณคือการพิจารณาไตร่ตรองก่อนตัดสินใจ'),
    Q('secondary','thai','ข้อใดใช้ภาษาระดับทางการได้เหมาะสมที่สุด?',['งานนี้เจ๋งมาก','ขอแจ้งให้ทราบว่าได้ดำเนินการเรียบร้อยแล้ว','เรื่องนี้โอเคเลย','เดี๋ยวจัดให้'],1,'เป็นถ้อยคำสุภาพ ชัดเจน และเหมาะกับการสื่อสารทางการ'),
    Q('secondary','thai','การอ่านจับใจความควรพิจารณาสิ่งใดเป็นสำคัญ?',['จำนวนคำในเรื่อง','ใจความหลักและรายละเอียดสนับสนุน','คำยากทุกคำ','ชื่อผู้แต่งเท่านั้น'],1,'ใจความหลักบอกสาระสำคัญ ส่วนรายละเอียดช่วยสนับสนุน'),
    Q('secondary','english','Choose the correct passive voice: “The team completed the project.”',['The project completes the team.','The project was completed by the team.','The project is completing.','The team was completed by the project.'],1,'Past Simple Passive ใช้ was/were + past participle'),
    Q('secondary','english','Choose the best connector: “It was raining, ___ we stayed indoors.”',['because','although','so','unless'],2,'so ใช้เชื่อมเหตุและผล: ฝนตก ดังนั้นเราจึงอยู่ในบ้าน'),
    Q('secondary','english','Which word is closest in meaning to “reluctant”?',['unwilling','excited','certain','careless'],0,'Reluctant หมายถึงไม่เต็มใจหรือลังเล'),
    Q('secondary','english','Choose the correct reported speech: He said, “I am tired.”',['He said he is tired.','He said that he was tired.','He says that I was tired.','He said that I am tired.'],1,'เมื่อรายงานคำพูดในอดีต มักเปลี่ยน am เป็น was'),
    Q('secondary','social','หลักนิติธรรมมีสาระสำคัญตรงกับข้อใด?',['ผู้มีอำนาจอยู่เหนือกฎหมาย','ทุกคนอยู่ภายใต้กฎหมายที่เป็นธรรม','ใช้กฎหมายเฉพาะกับประชาชน','ตัดสินคดีตามความรู้สึก'],1,'หลักนิติธรรมกำหนดให้กฎหมายใช้กับทุกคนอย่างเสมอภาคและเป็นธรรม'),
    Q('secondary','social','อุปสงค์โดยทั่วไปหมายถึงอะไร?',['ปริมาณสินค้าที่ผู้ผลิตเสนอขาย','ความต้องการซื้อที่มีอำนาจซื้อรองรับ','จำนวนสินค้าที่เหลือในคลัง','ต้นทุนการผลิตสินค้า'],1,'อุปสงค์คือความต้องการซื้อสินค้าหรือบริการ ณ ระดับราคาต่าง ๆ'),
    Q('secondary','social','การเปลี่ยนแปลงสภาพภูมิอากาศในปัจจุบันเกี่ยวข้องกับสาเหตุใดมากที่สุด?',['การเพิ่มขึ้นของก๊าซเรือนกระจกจากกิจกรรมมนุษย์','การเปลี่ยนแปลงข้างขึ้นข้างแรม','การเกิดสุริยุปราคา','การหมุนรอบตัวเองของโลก'],0,'การปล่อยก๊าซเรือนกระจกจากเชื้อเพลิงฟอสซิลและการเปลี่ยนแปลงการใช้ที่ดินเป็นปัจจัยสำคัญ'),
    Q('secondary','social','ข้อใดเป็นตัวอย่างของการมีส่วนร่วมทางประชาธิปไตย?',['เผยแพร่ข้อมูลเท็จ','รับฟังเหตุผลและใช้สิทธิเลือกตั้ง','บังคับให้ผู้อื่นเห็นด้วย','ละเมิดสิทธิของคนเห็นต่าง'],1,'การเลือกตั้งและการรับฟังความเห็นต่างเป็นส่วนหนึ่งของการมีส่วนร่วมอย่างประชาธิปไตย'),
    // Primary: medium and challenging practice
    Q('primary','math','มีลูกอม 36 เม็ด แบ่งให้เด็ก 4 คนเท่า ๆ กัน แต่ละคนได้กี่เม็ด?',['8','9','10','12'],1,'นำ 36 ÷ 4 ได้ 9 เม็ด','medium'),
    Q('primary','math','รูปแบบ 3, 6, 12, 24, … จำนวนถัดไปคือเท่าใด?',['30','36','42','48'],3,'แต่ละจำนวนคูณ 2 ดังนั้น 24 × 2 = 48','hard'),
    Q('primary','science','ถ้านำน้ำแข็งวางไว้ในห้องที่อุ่น น้ำแข็งจะเปลี่ยนเป็นอะไร?',['ไอน้ำทันที','น้ำเหลว','ดิน','อากาศ'],1,'น้ำแข็งได้รับความร้อนและหลอมเหลวเป็นน้ำ','medium'),
    Q('primary','science','ถ้าพืชได้รับแสงน้อยมากเป็นเวลานาน สิ่งใดมีแนวโน้มเกิดขึ้น?',['สร้างอาหารได้ลดลง','รากเปลี่ยนเป็นดอก','ไม่ต้องใช้น้ำอีก','ใบกลายเป็นหิน'],0,'แสงเป็นพลังงานที่พืชใช้ในการสังเคราะห์ด้วยแสง','hard'),
    Q('primary','english','Choose the correct word: “There ___ three apples on the table.”',['is','are','am','be'],1,'ใช้ are กับคำนามพหูพจน์ three apples','medium'),
    Q('primary','english','Choose the correct sentence for a habit.',['He play football every day.','He plays football every day.','He playing football every day.','He played football every day tomorrow.'],1,'ประธาน He ใน Present Simple ใช้กริยาเติม -s','hard'),
    // Secondary: easier and more challenging practice
    Q('secondary','math','ร้อยละ 25 ของ 80 มีค่าเท่าใด?',['10','15','20','25'],2,'25% เท่ากับหนึ่งในสี่ และ 80 ÷ 4 = 20','easy'),
    Q('secondary','math','ถ้า x + y = 10 และ x − y = 2 แล้ว x มีค่าเท่าใด?',['4','5','6','8'],2,'บวกสมการได้ 2x = 12 จึงได้ x = 6','hard'),
    Q('secondary','science','หน่วยพื้นฐานของสิ่งมีชีวิตคืออะไร?',['อวัยวะ','เนื้อเยื่อ','เซลล์','ระบบอวัยวะ'],2,'เซลล์เป็นหน่วยพื้นฐานด้านโครงสร้างและการทำงานของสิ่งมีชีวิต','easy'),
    Q('secondary','science','วัตถุมีมวล 2 กิโลกรัม เคลื่อนที่ด้วยความเร่ง 3 เมตรต่อวินาทีกำลังสอง แรงลัพธ์เท่าใด?',['1 นิวตัน','5 นิวตัน','6 นิวตัน','9 นิวตัน'],2,'ใช้ F = ma = 2 × 3 = 6 นิวตัน','hard'),
    Q('secondary','english','Choose the correct form: “I have lived here ___ 2020.”',['for','since','during','from'],1,'ใช้ since กับจุดเริ่มต้นของเวลา เช่น since 2020','easy'),
    Q('secondary','english','Choose the correct reported speech: “She said, ‘I can swim.’”',['She said she can swim.','She said she could swim.','She says she could swim.','She said I could swim.'],1,'เมื่อเปลี่ยนคำพูดเป็น reported speech ในอดีต can มักเปลี่ยนเป็น could','hard'),
    // University-level subject practice
    Q('university','math','เมทริกซ์ 2×2 มีสมาชิกแถวแรกเป็น 1, 2 และแถวที่สองเป็น 0, 3 ดีเทอร์มิแนนต์มีค่าเท่าใด?',['1','2','3','5'],2,'ดีเทอร์มิแนนต์คำนวณจาก (1×3) − (2×0) = 3','easy'),
    Q('university','math','อนุพันธ์ของ f(x) = x³ − 4x ที่ x = 2 มีค่าเท่าใด?',['4','6','8','10'],2,'f\'(x) = 3x² − 4 ดังนั้น f\'(2) = 12 − 4 = 8','hard'),
    Q('university','math','ถ้าค่าเฉลี่ยของข้อมูล 2, 4, 6, 8 และ x เท่ากับ 6 แล้ว x เท่ากับเท่าใด?',['8','9','10','12'],2,'ผลรวมที่ต้องมีคือ 5 × 6 = 30; ผลรวมสี่จำนวนแรกคือ 20 จึงได้ x = 10','medium'),
    Q('university','math','ลิมิตของ (x² − 1)/(x − 1) เมื่อ x เข้าใกล้ 1 มีค่าเท่าใด?',['0','1','2','ไม่มีลิมิต'],2,'แยกตัวประกอบเป็น (x−1)(x+1) แล้วพิจารณา x+1 เมื่อ x เข้าใกล้ 1 ได้ 2','hard'),
    Q('university','science','ในระบบ SI หน่วยของความจุไฟฟ้าคือข้อใด?',['โอห์ม','ฟารัด','เวเบอร์','เทสลา'],1,'ความจุไฟฟ้ามีหน่วย SI เป็นฟารัด (farad)','easy'),
    Q('university','science','กระบวนการใดทำให้ DNA หนึ่งโมเลกุลสร้างสำเนา DNA ได้สองโมเลกุลก่อนการแบ่งเซลล์?',['การถอดรหัส','การแปลรหัส','การจำลองแบบ DNA','การสังเคราะห์โปรตีน'],2,'DNA replication คือการจำลองสารพันธุกรรมก่อนการแบ่งเซลล์','medium'),
    Q('university','science','ก๊าซอุดมคติ 1 โมล ที่อุณหภูมิคงที่ หากลดปริมาตรเหลือครึ่งหนึ่ง ความดันจะเปลี่ยนอย่างไร?',['ลดลงครึ่งหนึ่ง','เพิ่มเป็นสองเท่า','คงเดิม','เพิ่มเป็นสี่เท่า'],1,'ตามกฎของบอยล์ เมื่ออุณหภูมิคงที่ ความดันแปรผกผันกับปริมาตร','hard'),
    Q('university','english','Choose the correct sentence.',['The students is ready.','The students are ready.','The students am ready.','The students be ready.'],1,'The students เป็นประธานพหูพจน์ จึงใช้ are','easy'),
    Q('university','english','Choose the correct completion: “Had I known about the delay, I ___ earlier.”',['will leave','would leave','would have left','had left'],2,'โครงสร้าง Third Conditional ใช้ Had + past participle และ would have + past participle','hard'),
    Q('university','english','Which word is closest in meaning to “ubiquitous”?',['rare','present everywhere','temporary','uncertain'],1,'Ubiquitous หมายถึงมีอยู่ทั่วไปหรือพบได้แทบทุกแห่ง','medium'),
    Q('university','english','Choose the grammatically correct sentence.',['Neither of the answers are correct.','Neither of the answers is correct.','Neither answers is correct.','Neither of answer are correct.'],1,'Neither ทำหน้าที่เป็นประธานเอกพจน์ในโครงสร้างนี้ จึงใช้ is','hard'),
    // IQ / reasoning practice across all study stages. These are puzzle items, not clinical IQ questions.
    Q('primary','iq','ลำดับ 2, 4, 6, 8, … จำนวนถัดไปคือเท่าใด?',['9','10','11','12'],1,'เพิ่มขึ้นครั้งละ 2 จึงได้ 10','easy'),
    Q('primary','iq','ถ้าทุกกล่องมีดินสอ 3 แท่ง กล่อง 4 ใบมีดินสอทั้งหมดกี่แท่ง?',['7','9','12','16'],2,'คูณจำนวนกล่องกับดินสอต่อกล่อง 4 × 3 = 12','medium'),
    Q('primary','iq','มะลิสูงกว่าบี และบีสูงกว่าต้น ใครเตี้ยที่สุด?',['มะลิ','บี','ต้น','สูงเท่ากัน'],2,'เมื่อลำดับความสูงเป็น มะลิ > บี > ต้น ต้นจึงเตี้ยที่สุด','hard'),
    Q('secondary','iq','ลำดับ 3, 6, 12, 24, … จำนวนถัดไปคือเท่าใด?',['30','36','42','48'],3,'แต่ละพจน์คูณ 2 จึงได้ 48','easy'),
    Q('secondary','iq','ถ้า A มาก่อน B, B มาก่อน C และ D มาหลัง C ใครอยู่ลำดับที่สาม?',['A','B','C','D'],2,'ลำดับคือ A, B, C, D ดังนั้นลำดับที่สามคือ C','medium'),
    Q('secondary','iq','หนังสือสัมพันธ์กับการอ่าน เช่น ส้อมสัมพันธ์กับสิ่งใด?',['เขียน','รับประทาน','เดิน','ฟัง'],1,'หนังสือเป็นเครื่องมือสำหรับอ่าน ส่วนส้อมเป็นเครื่องมือสำหรับรับประทาน','hard'),
    Q('university','iq','ลำดับ 1, 1, 2, 3, 5, 8, … จำนวนถัดไปคือเท่าใด?',['11','12','13','15'],2,'แต่ละพจน์เป็นผลบวกของสองพจน์ก่อนหน้า 5 + 8 = 13','easy'),
    Q('university','iq','ถ้าข้อสรุป “ทุก A เป็น B” และ “ไม่มี B เป็น C” เป็นจริง ข้อใดต้องเป็นจริง?',['บาง A เป็น C','ไม่มี A เป็น C','ทุก C เป็น A','บาง B เป็น A'],1,'เมื่อ A ทั้งหมดอยู่ในกลุ่ม B และ B ไม่มีสมาชิกที่เป็น C จึงไม่มี A ที่เป็น C','medium'),
    Q('university','iq','ตัวเลขสองจำนวนมีผลรวม 14 และผลคูณ 45 ค่าผลต่างสัมบูรณ์ของสองจำนวนคือเท่าใด?',['2','3','4','5'],2,'จำนวนคือ 5 และ 9 เพราะ 5+9=14 และ 5×9=45 ผลต่างคือ 4'),
    // Expanded practice pool: more reasoning patterns and university-level breadth
    Q('primary','iq','ถ้าวันนี้เป็นวันพุธ อีก 2 วันจะเป็นวันอะไร?',['วันพฤหัสบดี','วันศุกร์','วันเสาร์','วันอาทิตย์'],1,'นับถัดจากวันพุธไปสองวัน คือวันพฤหัสบดีและวันศุกร์','medium'),
    Q('primary','iq','สิ่งใดแตกต่างจากพวกมากที่สุด?',['มะม่วง','กล้วย','แครอต','ส้ม'],2,'แครอตเป็นผัก ส่วนตัวเลือกอื่นเป็นผลไม้','hard'),
    Q('secondary','iq','ลำดับ 2, 6, 12, 20, 30, … จำนวนถัดไปคือเท่าใด?',['36','40','42','44'],2,'ผลต่างเพิ่มทีละ 2 คือ 4, 6, 8, 10 ดังนั้นผลต่างถัดไปคือ 12 และได้ 42','hard'),
    Q('secondary','iq','ถ้า A สูงกว่า B และ B สูงกว่า C ข้อใดเป็นจริงแน่นอน?',['C สูงกว่า A','A สูงกว่า C','A และ C สูงเท่ากัน','สรุปไม่ได้'],1,'ความสัมพันธ์เรียงลำดับถ่ายทอดได้ เมื่อ A > B และ B > C จึงได้ A > C','medium'),
    Q('university','iq','กำหนดว่า P → Q เป็นจริง และ P เป็นจริง ตามตรรกศาสตร์ Q มีสถานะอย่างไร?',['เป็นจริง','เป็นเท็จ','จริงและเท็จพร้อมกัน','ยังสรุปไม่ได้'],0,'นี่คือรูปแบบการอนุมาน modus ponens เมื่อ P และ P → Q เป็นจริง จึงสรุป Q ได้','medium'),
    Q('university','iq','ลำดับ 1, 4, 9, 16, 25, … จำนวนถัดไปคือเท่าใด?',['30','32','36','49'],2,'เป็นกำลังสองของจำนวนเต็มเรียงกัน 1², 2², 3², 4², 5² ดังนั้นถัดไปคือ 6² = 36','easy'),
    Q('university','math','อินทิกรัลไม่จำกัดของ 2x มีค่าเท่าใด?',['x² + C','2x² + C','x + C','ln|x| + C'],0,'ปฏิยานุพันธ์ของ 2x คือ x² และต้องบวกค่าคงที่ C','medium'),
    Q('university','math','ถ้าเวกเตอร์ u = (2, 1) และ v = (3, 4) ผลคูณจุด u · v เท่ากับเท่าใด?',['7','8','10','14'],2,'ผลคูณจุดคือ 2×3 + 1×4 = 10','easy'),
    Q('university','science','คู่เบสใดจับคู่กันตามปกติใน DNA?',['A–G และ C–T','A–T และ C–G','A–C และ G–T','A–U และ C–G'],1,'ใน DNA อะดีนีนจับคู่กับไทมีน และไซโทซีนจับคู่กับกวานีน','medium'),
    Q('university','science','เอนไซม์ช่วยเร่งปฏิกิริยาเคมีโดยทำสิ่งใดเป็นหลัก?',['เพิ่มพลังงานผลิตภัณฑ์','ลดพลังงานก่อกัมมันต์','เพิ่มอุณหภูมิของระบบ','เปลี่ยนสมดุลของปฏิกิริยา'],1,'เอนไซม์เพิ่มอัตราปฏิกิริยาโดยลดพลังงานก่อกัมมันต์ ไม่ได้เปลี่ยนตำแหน่งสมดุล','hard'),
    Q('university','english','Choose the sentence with the correct use of a concessive clause.',['Although it was late, we continued working.','Because it was late, but we continued working.','Despite it was late, we continued working.','Although of the delay, we continued working.'],0,'Although ใช้ตามด้วยอนุประโยคที่มีประธานและกริยาได้ถูกต้องในประโยคนี้','medium'),
    Q('university','english','Choose the correct relative pronoun: “The researcher ___ article was published won an award.”',['who','whom','whose','which'],2,'whose แสดงความเป็นเจ้าของ โดย article เป็นผลงานของ researcher','hard'),
    Q('university','thai','ข้อความ “เขากล้าหาญดุจราชสีห์” ใช้ภาพพจน์ชนิดใด?',['อุปลักษณ์','อุปมา','บุคลาธิษฐาน','อติพจน์'],1,'คำว่า “ดุจ” แสดงการเปรียบเทียบอย่างชัดเจน เป็นอุปมา','easy'),
    Q('university','thai','ข้อใดอธิบายการใช้ภาษาเชิงวิชาการได้เหมาะสมที่สุด?',['ใช้ถ้อยคำกำกวมเพื่อเปิดกว้าง','ใช้คำเฉพาะอย่างสม่ำเสมอและอธิบายหลักฐาน','เน้นคำอุทานเพื่อสร้างอารมณ์','หลีกเลี่ยงการอ้างอิงทุกชนิด'],1,'ภาษาเชิงวิชาการควรชัดเจน ใช้ศัพท์อย่างสม่ำเสมอ และสนับสนุนข้อกล่าวอ้างด้วยหลักฐาน','medium'),
    Q('university','thai','ข้อใดเป็นลักษณะสำคัญของการอ้างอิงแหล่งข้อมูลในงานวิชาการ?',['ทำให้ข้อความยาวขึ้น','ช่วยให้ตรวจสอบที่มาของข้อมูลได้','ใช้แทนการวิเคราะห์ของผู้เขียน','จำเป็นเฉพาะเมื่อคัดลอกทั้งย่อหน้า'],1,'การอ้างอิงช่วยระบุที่มาของแนวคิดและข้อมูล ทำให้ผู้อ่านตรวจสอบย้อนกลับได้','hard'),
    Q('university','thai','ในย่อหน้าที่มีประโยคหลักและประโยคสนับสนุน ประโยคหลักทำหน้าที่ใด?',['ยกตัวอย่างรายละเอียดเท่านั้น','สรุปใจความสำคัญของย่อหน้า','ระบุแหล่งอ้างอิงทั้งหมด','ขยายคำศัพท์ทุกคำ'],1,'ประโยคหลักบอกสาระสำคัญ ส่วนประโยคสนับสนุนให้เหตุผลหรือรายละเอียดประกอบ','medium'),
    Q('university','social','ภาษีแบบอัตราก้าวหน้ามีลักษณะอย่างไร?',['ทุกคนจ่ายอัตราเดียวกัน','อัตราภาษีเพิ่มขึ้นตามฐานรายได้','ผู้มีรายได้สูงได้รับยกเว้นเสมอ','เก็บเฉพาะจากการนำเข้าสินค้า'],1,'ภาษีอัตราก้าวหน้ากำหนดอัตราสูงขึ้นเมื่อฐานรายได้สูงขึ้นตามช่วงที่กฎหมายกำหนด','medium'),
    Q('university','social','ต้นทุนค่าเสียโอกาสหมายถึงอะไร?',['ค่าใช้จ่ายทางบัญชีทั้งหมด','มูลค่าของทางเลือกที่ดีที่สุดซึ่งต้องสละไป','ราคาสินค้าหลังหักภาษี','ผลกำไรที่เกิดขึ้นจริงเท่านั้น'],1,'ต้นทุนค่าเสียโอกาสคือคุณค่าของทางเลือกที่ดีที่สุดที่ไม่ได้เลือก','easy'),
    Q('university','social','แนวคิดการแบ่งแยกอำนาจในระบอบประชาธิปไตยมีจุดมุ่งหมายสำคัญอย่างไร?',['รวมอำนาจไว้ที่ฝ่ายเดียว','ลดการตรวจสอบระหว่างองค์กร','ถ่วงดุลและป้องกันการใช้อำนาจเกินขอบเขต','ยกเลิกกระบวนการนิติบัญญัติ'],2,'การแยกอำนาจและการตรวจสอบถ่วงดุลช่วยจำกัดการรวมศูนย์และการใช้อำนาจโดยมิชอบ','medium'),
    Q('university','social','โดยทั่วไป ผลิตภัณฑ์มวลรวมภายในประเทศ (GDP) วัดสิ่งใด?',['มูลค่าตลาดหุ้นทั้งหมด','มูลค่าสินค้าและบริการขั้นสุดท้ายที่ผลิตภายในประเทศในช่วงเวลาหนึ่ง','รายได้ของพลเมืองที่อยู่ต่างประเทศเท่านั้น','มูลค่าทรัพย์สินสะสมของรัฐบาล'],1,'GDP วัดมูลค่าตลาดของสินค้าและบริการขั้นสุดท้ายที่ผลิตภายในอาณาเขตประเทศในช่วงเวลาที่กำหนด','hard'),
  ];
  const subjectNames={all:'รวมทุกวิชา',math:'คณิตศาสตร์',science:'วิทยาศาสตร์',thai:'ภาษาไทย',english:'ภาษาอังกฤษ',social:'สังคมศึกษา',iq:'เชาวน์ปัญญา (IQ)'};
  const levelNames={primary:'ประถมศึกษา',secondary:'มัธยมศึกษา',university:'มหาวิทยาลัย'};
  const difficultyNames={all:'ทุกระดับ',easy:'พื้นฐาน',medium:'ปานกลาง',hard:'ท้าทาย'};
  let quizSet=[],quizIndex=0,quizScore=0,quizWaiting=false,quizResults=[],quizRoundId=null,quizBusy=false;
  function availableQuizQuestions(){
    const level=$('quizLevel').value,subject=$('quizSubject').value,difficulty=$('quizDifficulty').value;
    return questionBank.filter(q=>q.level===level&&(subject==='all'||q.subject===subject)&&(difficulty==='all'||q.difficulty===difficulty));
  }
  updateGameAvailability();
  let quizAvailabilityRequest=0;
  const examTrackNames={general:'ฝึกทั่วไป',highschool:'สอบเข้า ม.ปลาย',posn:'สอวน. / โอลิมปิกวิชาการ',university:'สอบเข้ามหาวิทยาลัย'};
  async function updateQuizAvailability(){
    const request=++quizAvailabilityRequest;
    const level=$('quizLevel').value,subject=$('quizSubject').value,difficulty=$('quizDifficulty').value,examTrack=$('quizExamTrack').value;
    const selected=Number($('quizCount').value);
    $('quizAvailable').textContent='กำลังนับ…';
    $('quizAvailabilityNote').textContent='กำลังตรวจจำนวนโจทย์ในคลังข้อสอบออนไลน์';
    $('quizStart').disabled=true;
    try{
      if(!currentUser)throw new Error('LOGIN_REQUIRED');
      const result=await apiRequest('/api/game/pool',{method:'POST',body:{level,subject,difficulty,mode:'quiz',examTrack}});
      if(request!==quizAvailabilityRequest)return;
      const count=Number(result.count||0);
      $('quizAvailable').textContent=`${count} ข้อ`;
      $('quizAvailabilityNote').textContent=count===0?'ยังไม่มีโจทย์ในชุดนี้ · ลองเปลี่ยนระดับ วิชา หรือสนามสอบ':`มีโจทย์ ${count} ข้อ · เริ่มทำได้สูงสุด ${Math.min(count,selected)} ข้อต่อชุด · รางวัลเพิ่มตามความยาก`;
      $('quizStart').disabled=count===0;
      $('quizStart').style.opacity=count===0?'.55':'1';
    }catch(error){
      if(request!==quizAvailabilityRequest)return;
      const count=examTrack==='general'?availableQuizQuestions().length:0;
      $('quizAvailable').textContent=examTrack==='general'?`${count} ข้อ`:'—';
      $('quizAvailabilityNote').textContent=error.message==='LOGIN_REQUIRED'?'เข้าสู่ระบบเพื่อดูจำนวนข้อสอบและรับรางวัล':examTrack==='general'?`มีโจทย์ฝึกทั่วไป ${count} ข้อ · เข้าสู่ระบบเพื่อเริ่มทำ`:'เชื่อมต่อคลังข้อสอบไม่ได้ · ตรวจสอบการ Deploy solomon-api และ Migration 009';
      $('quizStart').disabled=true;
      $('quizStart').style.opacity='.55';
    }
  }
  document.querySelectorAll('#quizLevelOptions [data-level]').forEach(btn=>btn.addEventListener('click',()=>{
    $('quizLevel').value=btn.dataset.level;
    document.querySelectorAll('#quizLevelOptions [data-level]').forEach(b=>{const active=b===btn;b.classList.toggle('active',active);b.setAttribute('aria-pressed',String(active));});
    updateQuizAvailability();
  }));
  document.querySelectorAll('#quizSubjectCards [data-subject]').forEach(btn=>btn.addEventListener('click',()=>{
    $('quizSubject').value=btn.dataset.subject;
    document.querySelectorAll('#quizSubjectCards [data-subject]').forEach(b=>{const active=b===btn;b.classList.toggle('active',active);b.setAttribute('aria-pressed',String(active));});
    updateQuizAvailability();
  }));
  document.querySelectorAll('#quizDifficultyOptions [data-difficulty]').forEach(btn=>btn.addEventListener('click',()=>{
    $('quizDifficulty').value=btn.dataset.difficulty;
    document.querySelectorAll('#quizDifficultyOptions [data-difficulty]').forEach(b=>{const active=b===btn;b.classList.toggle('active',active);b.setAttribute('aria-pressed',String(active));});
    updateQuizAvailability();
  }));
  $('quizCount').addEventListener('change',updateQuizAvailability);
  $('quizExamTrack').addEventListener('change',()=>{
    const track=$('quizExamTrack').value;
    const preferred=track==='university'?'university':track==='posn'||track==='highschool'?'secondary':$('quizLevel').value;
    if(preferred!==$('quizLevel').value){
      $('quizLevel').value=preferred;
      document.querySelectorAll('#quizLevelOptions [data-level]').forEach(b=>{const active=b.dataset.level===preferred;b.classList.toggle('active',active);b.setAttribute('aria-pressed',String(active));});
    }
    updateQuizAvailability();
  });

  function showQuizQuestion(){
    const q=quizSet[quizIndex];
    $('quizProgress').textContent=`ข้อ ${quizIndex+1} / ${quizSet.length}`;
    $('quizSubjectLabel').textContent=`${subjectNames[q.subject]} · ${difficultyNames[q.difficulty]}`;
    $('quizProgressFill').style.width=`${(quizIndex/quizSet.length)*100}%`;
    $('quizQuestionArea').replaceChildren();
    const top=document.createElement('div');top.className='small muted';top.textContent=`${levelNames[q.level]||levelNames[$('quizLevel').value]} · ${subjectNames[q.subject]} · ${difficultyNames[q.difficulty]} · ${examTrackNames[$('quizExamTrack').value]} · ${q.examSource||'Solomon practice'}`;top.style.marginTop='15px';
    const h=document.createElement('h3');h.textContent=q.q;h.style.margin='8px 0 13px';h.style.lineHeight='1.7';
    $('quizQuestionArea').append(top,h);
    q.opts.forEach((opt,i)=>{
      const label=document.createElement('label');label.className='question-option';label.style.marginTop='8px';
      const input=document.createElement('input');input.type='radio';input.name='quizChoice';input.value=String(i);
      const span=document.createElement('span');span.textContent=opt;label.append(input,span);$('quizQuestionArea').appendChild(label);
    });
    $('quizFeedback').textContent='เลือกคำตอบที่คิดว่าถูก แล้วกด “ส่งคำตอบ”';
    $('quizNext').classList.remove('hidden');$('quizNext').textContent='ส่งคำตอบ';quizWaiting=false;
  }
  $('quizStart').addEventListener('click',async()=>{
    if(!currentUser){showAuthMode('login');$('authMessage').textContent='เข้าสู่ระบบก่อนเพื่อรับ EXP และบันทึกผลแบบทดสอบ';$('authModal').showModal();return;}
    const requested=Number($('quizCount').value);
    const selection={level:$('quizLevel').value,subject:$('quizSubject').value,difficulty:$('quizDifficulty').value,count:requested,mode:'quiz',examTrack:$('quizExamTrack').value};
    $('quizStart').disabled=true;$('quizFeedback').textContent='กำลังเตรียมข้อสอบ '+examTrackNames[selection.examTrack]+' จากคลังออนไลน์…';
    try{
      const result=await apiRequest('/api/game/start',{method:'POST',body:selection});
      quizRoundId=result.roundId;quizSet=result.questions;quizIndex=0;quizScore=0;quizResults=[];quizWaiting=false;
      showQuizQuestion();$('quizSubjectLabel').textContent=examTrackNames[selection.examTrack]+' · '+levelNames[selection.level]+' · '+subjectNames[selection.subject];
      if(quizSet.length<requested)$('quizFeedback').textContent='ชุดนี้มีโจทย์ '+quizSet.length+' ข้อ จะแสดงทั้งหมดที่มีในขณะนี้';
    }catch(error){$('quizFeedback').textContent=(error.message||'เริ่มทำข้อสอบไม่สำเร็จ')+(error.payload?.hint?' · '+error.payload.hint:'')+(error.status===404?' · กรุณารัน Migration 009 และตรวจว่ามีโจทย์ในสนามสอบนี้':'');}
    finally{$('quizStart').disabled=false;updateQuizAvailability();}
  });
  $('quizNext').addEventListener('click',async()=>{
    if(quizBusy)return;
    if(!quizWaiting){
      const checked=document.querySelector('input[name="quizChoice"]:checked');
      if(!checked){$('quizFeedback').textContent='เลือกคำตอบก่อนนะ';return;}
      const q=quizSet[quizIndex],choice=Number(checked.value);
      quizBusy=true;$('quizNext').disabled=true;$('quizFeedback').textContent='กำลังตรวจคำตอบจากเซิร์ฟเวอร์…';
      try{
        const result=await apiRequest('/api/game/'+encodeURIComponent(quizRoundId)+'/answer',{method:'POST',body:{questionId:q.id,choiceIndex:choice}});
        const correct=!!result.correct;if(correct)quizScore++;
        quizResults.push({q,choice,correct,correctAnswer:result.correctAnswer,explanation:result.explanation});
        document.querySelectorAll('input[name="quizChoice"]').forEach(el=>{el.disabled=true;el.closest('.question-option').classList.toggle('answer-correct',Number(el.value)===result.correctIndex);el.closest('.question-option').classList.toggle('answer-wrong',el.checked&&!correct);});
        if(result.stats)applyServerStats(result.stats);
        if(result.xpEarned||result.coinsEarned)showRewardToast({xp:result.xpEarned||0,coins:result.coinsEarned||0,message:'📚 ตอบถูก รับ EXP และเหรียญทันที'});
        $('quizFeedback').textContent=(correct?'ถูกต้อง เก่งมาก':'ยังไม่ถูก ไม่เป็นไรนะ')+(result.xpEarned?' · +'+result.xpEarned+' EXP':'')+' · '+result.explanation;
        $('quizProgressFill').style.width=(((quizIndex+1)/quizSet.length)*100)+'%';
        $('quizNext').textContent=quizIndex===quizSet.length-1?'ดูผลและรับโบนัส':'ข้อถัดไป';quizWaiting=true;
        await refreshDailyPanel();
      }catch(error){$('quizFeedback').textContent=error.message||'ตรวจคำตอบไม่สำเร็จ กรุณาลองอีกครั้ง';}
      finally{quizBusy=false;$('quizNext').disabled=false;}
      return;
    }
    if(quizIndex<quizSet.length-1){quizIndex++;showQuizQuestion();return;}
    quizBusy=true;$('quizNext').disabled=true;$('quizFeedback').textContent='กำลังสรุปผลและบันทึกรางวัล…';
    try{
      const final=await apiRequest('/api/game/'+encodeURIComponent(quizRoundId)+'/finish',{method:'POST',body:{}});
      applyServerStats(final.stats);
      if(final.xpEarned||final.coinsEarned)showRewardToast({xp:final.xpEarned||0,coins:final.coinsEarned||0,message:final.won?'🏆 ทำแบบทดสอบครบ รับโบนัสพิเศษ!':'🎉 รับโบนัสจบแบบทดสอบแล้ว'});
      quizRoundId=null;data.quizRuns++;data.quizCorrect+=quizScore;checkBadges();
      const level=$('quizLevel').value,subject=$('quizSubject').value,difficulty=$('quizDifficulty').value;
      logActivity('quiz','ทำข้อสอบ '+examTrackNames[$('quizExamTrack').value],quizScore+'/'+quizSet.length+' คะแนน · '+levelNames[level]+' · '+subjectNames[subject]+' · '+difficultyNames[difficulty]);
      saveUserData();$('quizProgress').textContent='สรุปผล';$('quizProgressFill').style.width='100%';$('quizSubjectLabel').textContent='ทำครบแล้ว';
      const area=$('quizQuestionArea');area.replaceChildren();
      const result=document.createElement('div');result.className='quiz-placeholder';
      const icon=document.createElement('div');icon.className='quiz-placeholder-icon';icon.textContent=quizScore===quizSet.length?'🏆':'🌱';
      const score=document.createElement('div');score.className='score-ring';score.textContent=quizScore+'/'+quizSet.length;
      const title=document.createElement('h3');title.textContent=quizScore===quizSet.length?'ยอดเยี่ยมมาก!':quizScore>=quizSet.length/2?'ทำได้ดีมาก':'ฝึกต่ออีกนิดนะ';title.style.marginTop='12px';
      const desc=document.createElement('p');desc.textContent='ได้รับโบนัสจบรอบ +'+(final.xpEarned||0)+' EXP · +'+(final.coinsEarned||0)+' เหรียญ';
      result.append(icon,score,title,desc);area.appendChild(result);
      quizResults.forEach((item,i)=>{
        const card=document.createElement('div');card.className='card white';card.style.marginTop='9px';
        const qText=document.createElement('p');qText.className='small';qText.style.fontWeight='700';qText.textContent=(i+1)+'. '+(item.correct?'✓':'✕')+' '+item.q.q;
        const answer=document.createElement('p');answer.className='small muted';answer.style.marginTop='6px';answer.textContent='คำตอบ: '+item.correctAnswer+' · '+item.explanation;
        card.append(qText,answer);area.appendChild(card);
      });
      $('quizFeedback').textContent='ผลข้อสอบและรางวัลบันทึกบนเซิร์ฟเวอร์แล้ว · ความยากสูงได้รับโบนัสมากขึ้น';$('quizNext').classList.add('hidden');
      await refreshDailyPanel();renderLeaderboard();
    }catch(error){$('quizFeedback').textContent=error.message||'บันทึกผลแบบทดสอบไม่สำเร็จ กรุณาลองอีกครั้ง';}
    finally{quizBusy=false;$('quizNext').disabled=false;}
  });
  // ---------- Timed Mock Exam ----------
  let activeMockExam=null,mockTimerHandle=null,mockSubmitting=false;
  const mockTrackLabels={general:"ฝึกทั่วไป",highschool:"สอบเข้า ม.ปลาย",posn:"สอวน. / โอลิมปิกวิชาการ",university:"สอบเข้ามหาวิทยาลัย"};
  const mockSubjectLabels={all:"รวมทุกวิชา",math:"คณิตศาสตร์",science:"วิทยาศาสตร์",english:"ภาษาอังกฤษ",thai:"ภาษาไทย",social:"สังคมศึกษา",iq:"เชาวน์ปัญญา"};
  function formatMockTime(seconds){
    const s=Math.max(0,Math.floor(seconds));
    return String(Math.floor(s/60)).padStart(2,"0")+":"+String(s%60).padStart(2,"0");
  }
  function updateMockTimer(){
    if(!activeMockExam)return;
    const remaining=Math.max(0,Math.ceil((new Date(activeMockExam.endsAt).getTime()-Date.now())/1000));
    $("mockTimer").textContent=formatMockTime(remaining);
    $("mockTimer").style.color=remaining<=300?"#b45309":"#173b48";
    if(remaining<=0){$("mockFeedback").textContent="หมดเวลาสอบแล้ว กำลังส่งคำตอบอัตโนมัติ…";submitMockExam(true);}
  }
  function renderMockQuestions(questions){
    const list=$("mockQuestionList");list.replaceChildren();
    let savedAnswers={};try{savedAnswers=JSON.parse(localStorage.getItem("solomon_mock_answers")||"{}");}catch{savedAnswers={};}
    questions.forEach((q,index)=>{
      const card=document.createElement("article");card.className="card white";card.style.padding="15px";card.style.border="1px solid #e0e9e8";card.style.borderRadius="14px";
      const meta=document.createElement("p");meta.className="small muted";meta.textContent="ข้อ "+(index+1)+" · "+(mockSubjectLabels[q.subject]||q.subject)+" · "+({easy:"พื้นฐาน",medium:"ปานกลาง",hard:"ท้าทาย"}[q.difficulty]||"");
      const title=document.createElement("h4");title.textContent=q.q;title.style.lineHeight="1.7";title.style.margin="6px 0 10px";
      card.append(meta,title);
      q.opts.forEach((option,choiceIndex)=>{
        const label=document.createElement("label");label.className="question-option";label.style.marginTop="7px";
        const input=document.createElement("input");input.type="radio";input.name="mock_"+q.id;input.value=String(choiceIndex);
        const span=document.createElement("span");span.textContent=option;label.append(input,span);card.append(label);
      });
      list.append(card);
    });
    list.onchange=()=>{
      if(!activeMockExam)return;
      const answered=list.querySelectorAll('input[type="radio"]:checked').length;
      $("mockProgressFill").style.width=(answered/activeMockExam.questions.length*100)+"%";
      $("mockFeedback").textContent="ตอบแล้ว "+answered+" / "+activeMockExam.questions.length+" ข้อ · สามารถกลับมาแก้คำตอบก่อนส่งได้";
      const saved={};activeMockExam.questions.forEach(q=>{const selected=list.querySelector('input[name="mock_'+q.id+'"]:checked');if(selected)saved[q.id]=Number(selected.value);});
      localStorage.setItem("solomon_mock_answers",JSON.stringify(saved));
    };
  }
  async function startMockExam(){
    if(!currentUser){showAuthMode("login");$("authMessage").textContent="เข้าสู่ระบบก่อนเริ่มสนามสอบจำลอง";$("authModal").showModal();return;}
    $("mockStart").disabled=true;$("mockStatus").textContent="กำลังจัดชุดข้อสอบและเริ่มจับเวลา…";
    try{
      const body={examTrack:$("mockTrack").value,level:$("mockLevel").value,subject:$("mockSubject").value,count:Number($("mockCount").value),durationMinutes:Number($("mockDuration").value),passPercent:Number($("mockPass").value)};
      const result=await apiRequest("/api/mock/start",{method:"POST",body});
      activeMockExam={id:result.attemptId,endsAt:result.endsAt,questions:result.questions,total:result.total,passPercent:result.passPercent,examTrack:result.examTrack,startedAt:result.startedAt};
      localStorage.setItem("solomon_mock_attempt",result.attemptId);localStorage.setItem("solomon_mock_answers","{}");
      $("mockExamPanel").classList.add("hidden");$("mockResult").classList.add("hidden");$("mockExamWorkspace").classList.remove("hidden");
      $("mockTitle").textContent="สนามสอบจำลอง · "+mockTrackLabels[result.examTrack];
      $("mockMeta").textContent=result.total+" ข้อ · คะแนนเต็ม 100 · เกณฑ์ผ่าน "+result.passPercent+"% · เริ่ม "+new Date(result.startedAt).toLocaleString("th-TH");
      $("mockSubmit").disabled=false;$("mockSubmit").textContent="ส่งกระดาษคำตอบ";$("mockFeedback").textContent="ทำข้อสอบให้ครบก่อนหมดเวลา ระบบจะส่งอัตโนมัติเมื่อเวลาหมด";
      renderMockQuestions(result.questions);updateMockTimer();
      if(mockTimerHandle)clearInterval(mockTimerHandle);
      mockTimerHandle=setInterval(updateMockTimer,1000);
      $("mockExamWorkspace").scrollIntoView({behavior:"smooth",block:"start"});
    }catch(error){
      $("mockStatus").textContent=(error.message||"เริ่มข้อสอบไม่สำเร็จ")+(error.payload?.available!==undefined?" · มีโจทย์ "+error.payload.available+" ข้อ":"")+(error.payload?.hint?" · "+error.payload.hint:"");
    }finally{$("mockStart").disabled=false;}
  }
  async function resumeMockExam(){
    if(!currentUser)return;
    const attemptId=localStorage.getItem("solomon_mock_attempt");if(!attemptId)return;
    try{
      const result=await apiRequest("/api/mock/"+encodeURIComponent(attemptId));
      if(result.completed){localStorage.removeItem("solomon_mock_attempt");return;}
      activeMockExam={id:result.attemptId,endsAt:result.endsAt,questions:result.questions,total:result.total,passPercent:result.passPercent,examTrack:result.examTrack,startedAt:result.startedAt};
      $("mockExamPanel").classList.add("hidden");$("mockExamWorkspace").classList.remove("hidden");
      $("mockTitle").textContent="ทำข้อสอบต่อ · "+mockTrackLabels[activeMockExam.examTrack];
      $("mockMeta").textContent=result.total+" ข้อ · คะแนนเต็ม 100 · เกณฑ์ผ่าน "+result.passPercent+"%";
      renderMockQuestions(result.questions);$("mockSubmit").disabled=false;
      if(mockTimerHandle)clearInterval(mockTimerHandle);updateMockTimer();mockTimerHandle=setInterval(updateMockTimer,1000);
    }catch{localStorage.removeItem("solomon_mock_attempt");}
  }
  async function submitMockExam(auto=false){
    if(!activeMockExam||mockSubmitting)return;
    mockSubmitting=true;$("mockSubmit").disabled=true;$("mockFeedback").textContent=auto?"หมดเวลา · กำลังตรวจข้อสอบ…":"กำลังส่งคำตอบและตรวจคะแนน…";
    const answers=activeMockExam.questions.map(q=>{
      const selected=document.querySelector('input[name="mock_'+q.id+'"]:checked');
      return {questionId:q.id,choiceIndex:selected?Number(selected.value):-1};
    });
    try{
      const result=await apiRequest("/api/mock/"+encodeURIComponent(activeMockExam.id)+"/submit",{method:"POST",body:{answers}});
      if(mockTimerHandle)clearInterval(mockTimerHandle);mockTimerHandle=null;
      activeMockExam=null;localStorage.removeItem("solomon_mock_attempt");localStorage.removeItem("solomon_mock_answers");
      $("mockExamWorkspace").classList.add("hidden");$("mockResult").classList.remove("hidden");$("mockExamPanel").classList.remove("hidden");
      const box=$("mockResult");box.replaceChildren();
      const heading=document.createElement("p");heading.className="eyebrow";heading.textContent="MOCK EXAM RESULT";
      const title=document.createElement("h3");title.textContent=result.passed?"🏆 ยินดีด้วย คุณสอบผ่าน!":"📘 สรุปผลการสอบ";
      const score=document.createElement("div");score.style.cssText="font-size:42px;font-weight:800;margin:10px 0;color:#145d7a";score.textContent=result.scorePercent+" / 100 คะแนน";
      const details=document.createElement("p");details.textContent="ตอบถูก "+result.correct+" จาก "+result.total+" ข้อ · เกณฑ์ผ่าน "+result.passPercent+"% · "+(result.passed?"ผ่านเกณฑ์":"ยังไม่ผ่านเกณฑ์");
      const reward=document.createElement("p");reward.className="small muted";reward.textContent="รางวัลจากการสอบ: +"+(result.reward?.xpEarned||0)+" EXP · +"+(result.reward?.coinsEarned||0)+" เหรียญ";
      box.append(heading,title,score,details,reward);
      if(result.passed&&result.certificateCode){
        const cert=document.createElement("div");cert.id="mockCertificate";cert.style.cssText="margin:22px auto;padding:32px;text-align:center;max-width:850px;border:5px double #c69b2d;border-radius:8px;background:linear-gradient(135deg,#fffdf2,#f2faff)";
        const brand=document.createElement("p");brand.style.cssText="font-size:14px;letter-spacing:3px;color:#8a6a18;font-weight:700";brand.textContent="SOLOMON · CERTIFICATE OF ACHIEVEMENT";
        const certTitle=document.createElement("h2");certTitle.style.cssText="font-size:30px;margin:20px 0;color:#173b48";certTitle.textContent="ประกาศนียบัตร";
        const name=document.createElement("h3");name.style.cssText="font-size:25px;margin:14px 0";name.textContent=currentUser?.name||currentUser?.email||"ผู้เข้าสอบ";
        const body=document.createElement("p");body.style.cssText="line-height:2";body.textContent="ได้รับประกาศนียบัตรฉบับนี้เพื่อรับรองว่าสอบผ่านสนามสอบ "+(mockTrackLabels[result.examTrack]||result.examTrack)+" ด้วยคะแนน "+result.scorePercent+" จาก 100 คะแนน ซึ่งผ่านเกณฑ์ "+result.passPercent+"%";
        const date=document.createElement("p");date.className="small muted";date.textContent="ออกให้ ณ วันที่ "+new Date(result.submittedAt).toLocaleDateString("th-TH",{year:"numeric",month:"long",day:"numeric"});
        const code=document.createElement("p");code.style.cssText="font-size:13px;font-weight:700;letter-spacing:1px;margin-top:18px";code.textContent="รหัสใบประกาศ: "+result.certificateCode;
        const verify=document.createElement("p");verify.style.cssText="font-size:11px;color:#52666d";verify.textContent="ตรวจสอบใบประกาศได้ที่ "+apiUrl("/api/certificates/"+result.certificateCode);
        cert.append(brand,certTitle,document.createElement("hr"),name,body,date,code,verify);box.append(cert);
        const print=document.createElement("button");print.className="primary-btn";print.type="button";print.textContent="🖨️ พิมพ์ / บันทึกใบประกาศเป็น PDF";print.addEventListener("click",()=>window.print());box.append(print);
      }
      const review=document.createElement("details");review.style.marginTop="18px";
      const summary=document.createElement("summary");summary.textContent="ดูเฉลยและผลรายข้อ";review.append(summary);
      result.details.forEach((d,i)=>{
        const q=activeMockExam?.questions?.find(x=>x.id===d.questionId);
        const line=document.createElement("p");line.className="small";line.style.marginTop="8px";line.textContent=(i+1)+". "+(d.correct?"✓ ถูก":"✕ ผิด")+" · คำตอบที่ถูก: "+d.correctAnswer+" · "+d.explanation;review.append(line);
      });
      box.append(review);
      $("mockStatus").textContent=result.passed?"สอบผ่านแล้ว · ใบประกาศออกให้เรียบร้อย":"สอบเสร็จแล้ว · ลองฝึกและเข้าสอบใหม่ได้";
      if(result.reward?.xpEarned||result.reward?.coinsEarned)showRewardToast({xp:result.reward.xpEarned||0,coins:result.reward.coinsEarned||0,message:"🏅 สรุปผลสนามสอบจำลองแล้ว"});
      await refreshDailyPanel();renderLeaderboard();
      box.scrollIntoView({behavior:"smooth",block:"start"});
    }catch(error){
      $("mockFeedback").textContent=(error.message||"ส่งข้อสอบไม่สำเร็จ")+". กรุณาตรวจการเชื่อมต่อแล้วลองส่งอีกครั้ง";
      $("mockSubmit").disabled=false;
    }finally{mockSubmitting=false;}
  }
  $("mockStart").addEventListener("click",startMockExam);
  $("mockSubmit").addEventListener("click",()=>submitMockExam(false));
  $("mockSubject").addEventListener("change",()=>{
    const single=$("mockSubject").value!=="all";
    [...$("mockCount").options].forEach(option=>{option.disabled=single&&Number(option.value)>20;});
    if(single&&Number($("mockCount").value)>10)$("mockCount").value="10";
  });
  $("mockTrack").addEventListener("change",()=>{
    const track=$("mockTrack").value;
    $("mockLevel").value=track==="general"?"primary":track==="university"?"university":"secondary";
  });

  updateQuizAvailability();

  // ---------- Shared server accounts (same account works across devices) ----------
  let authMode='login';
  function showAuthMode(mode){
    authMode=mode;$('loginTab').classList.toggle('active',mode==='login');$('registerTab').classList.toggle('active',mode==='register');
    $('nameField').classList.toggle('hidden',mode!=='register');$('confirmPasswordField').classList.toggle('hidden',mode!=='register');$('authPasswordConfirm').required=mode==='register';$('accountSummary').classList.add('hidden');$('authTitle').textContent=mode==='login'?'เข้าสู่ระบบ':'สร้างบัญชีใหม่';
    $('authSubmit').textContent=mode==='login'?'เข้าสู่ระบบ':'สร้างบัญชี';$('authPassword').autocomplete=mode==='login'?'current-password':'new-password';$('authPasswordConfirm').value='';$('authMessage').textContent='';
    $('authForm').classList.remove('hidden');$('logoutButton').classList.toggle('hidden',!currentUser);
  }
  $('loginTab').addEventListener('click',()=>showAuthMode('login'));
  $('registerTab').addEventListener('click',()=>showAuthMode('register'));
  function updateAuthUI(){
    if(currentUser){$('authButton').textContent=`${currentUser.name||currentUser.email.split('@')[0]} · บัญชี`;$('logoutButton').classList.remove('hidden');}
    else{$('authButton').textContent='เข้าสู่ระบบ';$('logoutButton').classList.add('hidden');}
  }
  $('authButton').addEventListener('click',()=>{
    if(currentUser){$('authTitle').textContent='บัญชีของคุณ';$('authForm').classList.add('hidden');$('accountSummary').classList.remove('hidden');$('accountSummary').textContent=`เข้าสู่ระบบแล้วในชื่อ ${currentUser.name} · ${currentUser.email}`;$('logoutButton').classList.remove('hidden');}
    else{showAuthMode('login');$('authForm').classList.remove('hidden');$('accountSummary').classList.add('hidden');}
    $('authModal').showModal();
  });
  $('authForm').addEventListener('submit',async e=>{
    e.preventDefault();$('authSubmit').disabled=true;$('authMessage').textContent='กำลังเชื่อมต่อเซิร์ฟเวอร์…';
    try{
      const body={email:$('authEmail').value.trim().toLowerCase(),password:$('authPassword').value};
      if (!body.email) throw new Error('กรุณากรอกอีเมล');
      if (body.password.length < 8) throw new Error('รหัสผ่านต้องมีอย่างน้อย 8 ตัวอักษร');
      if (body.password.length > 128) throw new Error('รหัสผ่านต้องไม่เกิน 128 ตัวอักษร');
      if(authMode==='register'){
        body.name=$('authName').value.trim();
        if (body.name.length > 30) throw new Error('ชื่อที่ใช้แสดงต้องไม่เกิน 30 ตัวอักษร');
        if (body.password !== $('authPasswordConfirm').value) throw new Error('รหัสผ่านทั้งสองช่องไม่ตรงกัน');
      }
      const result=await supabaseAuthRequest(authMode,body);
      if(result.confirmationRequired){
        $('authMessage').textContent='สมัครบัญชีสำเร็จแล้ว กรุณาตรวจอีเมลเพื่อยืนยันบัญชีก่อนเข้าสู่ระบบ';
        return;
      }
      if(typeof result.token!=='string'||result.token.length<32)throw new Error('Supabase ไม่ได้ส่งโทเคนเข้าสู่ระบบ กรุณาลองอีกครั้ง');
      sessionStorage.setItem(AUTH_TOKEN_KEY,result.token);
      const authUser=result.user||{};
      let profile=null;
      try{profile=await apiRequest('/api/me');}catch{}
      const profileUser=profile?.user||{};
      currentUser={
        id:authUser.id||profileUser.id,
        email:authUser.email||profileUser.email||body.email,
        name:profileUser.name||authUser.user_metadata?.display_name||body.name||body.email.split('@')[0]
      };
      loadUserData();
      if(profileUser.stats)applyServerStats(profileUser.stats);
      updateAuthUI();$('authMessage').textContent=authMode==='register'?'สร้างบัญชีและเข้าสู่ระบบสำเร็จ':'เข้าสู่ระบบสำเร็จ';
      $('authForm').classList.add('hidden');$('accountSummary').classList.remove('hidden');$('accountSummary').textContent=`เข้าสู่ระบบแล้วในชื่อ ${currentUser.name} · ${currentUser.email}`;$('logoutButton').classList.remove('hidden');
      renderLeaderboard();refreshDailyPanel();updateQuizAvailability();resumeMockExam();
      window.setTimeout(()=>{if($('authModal').open)$('authModal').close();},250);
    }catch(error){$('authMessage').textContent=error.message||'เข้าสู่ระบบไม่สำเร็จ กรุณาลองใหม่';}
    finally{$('authSubmit').disabled=false;}
  });
  $('logoutButton').addEventListener('click',async()=>{
    try{await apiRequest('/api/auth/logout',{method:'POST',body:{}});}catch{}
    try { sessionStorage.removeItem(AUTH_TOKEN_KEY); } catch {}
    currentUser=null;applyEquippedCosmetics({});loadUserData();updateAuthUI();refreshDailyPanel();updateQuizAvailability();$('authForm').classList.remove('hidden');$('accountSummary').classList.add('hidden');$('authModal').close();renderLeaderboard();
  });
  async function restoreSession(){
    try {
      await apiRequest('/api/health');
      updateOnlineBadge(true);
    } catch (error) {
      updateOnlineBadge(false);
      const status = $('leaderboardStatus');
      if (status) status.textContent = error.message;
    }
    try{
      const result=await apiRequest('/api/me');
      currentUser={id:result.user.id,email:result.user.email,name:result.user.name};
      loadUserData();applyServerStats(result.user.stats);
    }catch{currentUser=null;loadUserData();}
    updateAuthUI();renderLeaderboard();await refreshDailyPanel();updateQuizAvailability();await resumeMockExam();
  }

  // ---------- Initial render ----------
  restoreSession();updateGameAvailability();renderLeaderboard();
  // Realtime is primary; polling is only a lightweight recovery path if the socket drops.
  window.setInterval(()=>{
    if(document.visibilityState==='visible'){
      if(!realtimeConnected)renderLeaderboard({announce:true});
      refreshDailyPanel();
    }
  },60000);
  document.addEventListener('visibilitychange',()=>{
    if(document.visibilityState==='visible'){
      renderLeaderboard();
      refreshDailyPanel();
      if(!realtimeConnected&&realtimeClient)startLeaderboardRealtime();
    }
  });
  window.addEventListener('beforeunload',()=>{stopMoodCamera();if(calmTimer){clearInterval(calmTimer);cancelRewardSession(calmSessionId);stopAmbient();}if(focusTimer){clearInterval(focusTimer);cancelRewardSession(focusSessionId);}stopGameMusic();});
