import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": Deno.env.get("ALLOWED_ORIGIN") || "https://fepbeam.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Vary": "Origin"
};
const json = (data: unknown, status=200) => new Response(JSON.stringify(data), {status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}});
const fail = (message:string,status=400) => json({error:message},status);
const url=Deno.env.get("SUPABASE_URL")!;
const anon=Deno.env.get("SUPABASE_ANON_KEY")!;
const service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const admin=createClient(url,service,{auth:{persistSession:false}});
const authClient=createClient(url,anon,{auth:{persistSession:false}});
const levels=["primary","secondary","university"];
const subjects=["math","science","english","thai","social","iq","all"];
const difficulties=["easy","medium","hard","all"];
const topicsBySubject:Record<string,string[]>={math:["arithmetic","algebra","geometry","statistics","calculus","linear_algebra","other"],science:["biology","chemistry","physics","earth_space","other"],english:["vocabulary","grammar","reading","writing","other"],thai:["grammar_th","reading_th","literature","other"],social:["history","geography","civics","economics","other"],iq:["patterns","logic","spatial","other"]};
const gradesByLevel:Record<string,string[]>={primary:["p1","p2","p3","p4","p5","p6"],secondary:["m1","m2","m3","m4","m5","m6"],university:["u1","u2","u3","u4"]};
const selectionIsValid=(x:any)=>!!x&&levels.includes(x.level)&&subjects.includes(x.subject)&&difficulties.includes(x.difficulty)&&["general","highschool","posn","university"].includes(x.examTrack)&&["all",...(gradesByLevel[x.level]||[])].includes(x.grade||"all")&&((x.topic||"all")==="all"||(x.subject!=="all"&&(topicsBySubject[x.subject]||[]).includes(x.topic)))&&(x.examTrack==="general"||(x.examTrack==="university"&&x.level==="university")||(["highschool","posn"].includes(x.examTrack)&&x.level==="secondary"));
const validQuestion=(q:any)=>!!q&&typeof q.id==="string"&&typeof q.q==="string"&&q.q.trim().length>0&&Array.isArray(q.opts)&&q.opts.length>=2&&q.opts.every((x:any)=>typeof x==="string"&&x.trim().length>0)&&Number.isInteger(q.answer)&&q.answer>=0&&q.answer<q.opts.length&&["math","science","english","thai","social","iq"].includes(q.subject)&&levels.includes(q.level)&&["easy","medium","hard"].includes(q.difficulty)&&["general","highschool","posn","university"].includes(q.exam_track)&&typeof q.topic==="string"&&(topicsBySubject[q.subject]||[]).includes(q.topic)&&(!q.grade||(gradesByLevel[q.level]||[]).includes(q.grade));
const matchesQuestionSelection=(q:any,s:any)=>validQuestion(q)&&(!s.subject||s.subject==="all"||q.subject===s.subject)&&(!s.topic||s.topic==="all"||q.topic===s.topic)&&(!s.level||q.level===s.level)&&(!s.difficulty||s.difficulty==="all"||q.difficulty===s.difficulty)&&(!s.grade||s.grade==="all"||q.grade===s.grade)&&(!s.examTrack||q.exam_track===s.examTrack);
const bangkokDate=()=>{
 const parts=new Intl.DateTimeFormat("en-US",{timeZone:"Asia/Bangkok",year:"numeric",month:"2-digit",day:"2-digit"}).formatToParts(new Date());
 const p=Object.fromEntries(parts.map(x=>[x.type,x.value]));
 return `${p.year}-${p.month}-${p.day}`;
};
const levelForXp=(xp:number)=>Math.floor(Math.sqrt(Math.max(0,xp)/100))+1;
const dailyQuests=[
 {id:"focus_25",title:"โฟกัส 25 นาที",description:"ทำ Focus Mode ให้ครบ 25 นาที",target:25,unit:"นาที",rewardXp:20,rewardCoins:10},
 {id:"focus_45",title:"Deep Focus 45 นาที",description:"ตั้งใจทำงานหรืออ่านหนังสือใน Focus Mode รวม 45 นาที",target:45,unit:"นาที",rewardXp:45,rewardCoins:22},
 {id:"calm_10",title:"พักใจ 10 นาที",description:"ใช้ Calm Mode ให้ครบ 10 นาที",target:10,unit:"นาที",rewardXp:15,rewardCoins:8},
 {id:"calm_20",title:"ดูแลใจ 20 นาที",description:"แบ่งเวลาพักใจด้วย Calm Mode รวม 20 นาที",target:20,unit:"นาที",rewardXp:30,rewardCoins:15},
 {id:"quiz_5",title:"ตอบถูก 5 ข้อ",description:"ตอบแบบทดสอบหรือข้อสอบฝึกให้ถูก 5 ข้อ",target:5,unit:"ข้อ",rewardXp:20,rewardCoins:10},
 {id:"exam_10",title:"พิชิตโจทย์ 10 ข้อ",description:"ตอบข้อสอบฝึกให้ถูก 10 ข้อ",target:10,unit:"ข้อ",rewardXp:55,rewardCoins:28},
 {id:"game_1",title:"ออกเดินทางในเกมดาว",description:"เล่นเกมดาวให้จบอย่างน้อย 1 รอบ",target:1,unit:"รอบ",rewardXp:15,rewardCoins:10},
 {id:"game_2",title:"นักสะสมดาว",description:"เล่นเกมดาวให้จบ 2 รอบ",target:2,unit:"รอบ",rewardXp:30,rewardCoins:18},
 {id:"mood_1",title:"เช็กอินอารมณ์",description:"บันทึกอารมณ์ของวันนี้",target:1,unit:"ครั้ง",rewardXp:10,rewardCoins:5}
];
const questsForDate=(date:string)=>{
 const seed=[...date].reduce((n,c)=>(n*31+c.charCodeAt(0))>>>0,7);
 const hash=(id:string)=>[...(`${seed}:${id}`)].reduce((n,c)=>(n*33+c.charCodeAt(0))>>>0,5381);
 return [...dailyQuests].sort((a,b)=>hash(a.id)-hash(b.id)).slice(0,3);
};
Deno.serve(async req=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 const requestUrl=new URL(req.url);
 const rawPath=requestUrl.searchParams.get("path")||requestUrl.searchParams.get("route")||"/";
 const normalizedPath=String(rawPath).startsWith("/")?String(rawPath):"/"+String(rawPath);
 const path=normalizedPath.length>1?normalizedPath.replace(/\/+$/,""):normalizedPath;
 try {
  if(path==="/api/health"&&req.method==="GET"){
    const checks=await Promise.all([
     admin.from("questions").select("id",{count:"exact",head:true}),
     admin.from("daily_activity").select("user_id",{count:"exact",head:true}),
     admin.from("daily_checkins").select("user_id",{count:"exact",head:true}),
     admin.from("shop_items").select("id",{count:"exact",head:true})
    ]);
    const names=["questions","daily_activity","daily_checkins","shop_items"];
    const tables=Object.fromEntries(checks.map((x,i)=>[names[i],{ready:!x.error,count:x.count??null,error:x.error?.code||null}]));
    return json({ok:true,service:"Solomon Supabase",version:"5.13.0",database:Object.values(tables).every(x=>x.ready)?"connected":"migration_required",tables,routes:["/api/auth/register","/api/auth/login","/api/me","/api/daily","/api/checkin","/api/quests/:id/claim","/api/shop","/api/activity","/api/session/start","/api/session/:id/finish","/api/game/pool","/api/game/start","/api/game/:id/answer","/api/game/:id/finish"]});
   }
  if(path==="/api/auth/register"&&req.method==="POST"){
   const b=await req.json(); const email=String(b.email||"").trim().toLowerCase(); const password=String(b.password||"");
   if(!/^\S+@\S+\.\S+$/.test(email)||password.length<8||password.length>128)return fail("กรุณาตรวจสอบอีเมลและรหัสผ่าน (อย่างน้อย 8 ตัวอักษร)");
   const {data,error}=await authClient.auth.signUp({email,password,options:{data:{display_name:String(b.name||email.split("@")[0]).slice(0,30)}}});
   if(error){
    const message=error.message||"สมัครบัญชีไม่สำเร็จ";
    const translated:Record<string,string>={"User already registered":"อีเมลนี้มีบัญชีอยู่แล้ว กรุณาเข้าสู่ระบบ","Password should be at least 6 characters":"รหัสผ่านสั้นเกินไป","Unable to validate email address: invalid format":"รูปแบบอีเมลไม่ถูกต้อง"};
    return fail(translated[message]||message,400);
   }
   if(!data.session)return fail("ระบบยังไม่อนุญาตให้เข้าใช้งานทันที กรุณาตรวจว่า Supabase Authentication > Providers > Email ปิด Confirm email แล้ว จากนั้นลองสมัครอีกครั้ง",503);
   return json({token:data.session.access_token,user:{id:data.user.id,email:data.user.email,name:data.user.user_metadata.display_name,stats:{}}},201);
  }
  if(path==="/api/auth/login"&&req.method==="POST"){
   const b=await req.json(); const {data,error}=await authClient.auth.signInWithPassword({email:String(b.email||"").trim().toLowerCase(),password:String(b.password||"")});
   if(error||!data.session){
    const message=error?.message||"Invalid login credentials";
    if(message==="Email not confirmed")return fail("กรุณายืนยันอีเมลก่อนเข้าสู่ระบบ",401);
    return fail("อีเมลหรือรหัสผ่านไม่ถูกต้อง",401);
   }
   const {data:p}=await admin.from("profiles").select("*").eq("id",data.user.id).maybeSingle();
   return json({token:data.session.access_token,user:{id:data.user.id,email:data.user.email,name:p?.display_name||data.user.email,stats:p||{}}});
  }
  const token=req.headers.get("authorization")?.replace(/^Bearer\s+/i,"");
  const {data:{user},error:authError}=await authClient.auth.getUser(token||"");
  const protectedPath=path.startsWith("/api/game/")||path.startsWith("/api/mock/")||path==="/api/me"||path==="/api/auth/logout"||path==="/api/daily"||path==="/api/checkin"||path==="/api/activity"||path.startsWith("/api/session/")||path.startsWith("/api/quests/")||path==="/api/shop";
  if(protectedPath&&(!user||authError))return fail("กรุณาเข้าสู่ระบบก่อนใช้งาน",401);
  if(path==="/api/auth/logout"&&req.method==="POST")return json({ok:true});
  if(path==="/api/me"&&req.method==="GET"){
   const {data:p}=await admin.from("profiles").select("*").eq("id",user!.id).single();
   return json({user:{id:user!.id,email:user!.email,name:p.display_name,stats:p}});
  }
  if(path==="/api/daily"&&req.method==="GET"){
   const date=bangkokDate();
   const [{data:p,error:pe},{data:a,error:ae},{data:claims,error:ce}]=await Promise.all([
    admin.from("profiles").select("*").eq("id",user!.id).single(),
    admin.from("daily_activity").select("*").eq("user_id",user!.id).eq("activity_date",date).maybeSingle(),
    admin.from("daily_quest_claims").select("quest_key").eq("user_id",user!.id).eq("quest_date",date)
   ]);
   if(pe)throw pe;if(ae)throw ae;if(ce)throw ce;
   const claimed=new Set((claims||[]).map((x:any)=>x.quest_key));
   const quests=questsForDate(date).map(q=>{
    const progress=q.id.startsWith("focus_")?Number(a?.focus_minutes||0):q.id.startsWith("calm_")?Number(a?.calm_minutes||0):q.id==="quiz_5"||q.id==="exam_10"?Number(a?.quiz_correct||0):q.id==="game_1"||q.id==="game_2"?Number(a?.game_rounds_completed||0):Number(a?.mood_entries||0);
    return {...q,progress:Math.min(progress,q.target),completed:progress>=q.target,claimed:claimed.has(q.id)};
   });
   return json({date,profile:{totalXp:p.total_xp,totalCoins:p.total_coins,totalStars:p.total_stars,level:levelForXp(Number(p.total_xp||0)),loginStreak:p.login_streak,bestLoginStreak:p.best_login_streak},checkinAvailable:p.last_checkin_date!==date,quests,questMode:"random-daily"});
  }

  if(path==="/api/shop"&&req.method==="GET"){
   const [{data:items,error:ie},{data:p,error:pe},{data:owned,error:oe}]=await Promise.all([
    admin.from("shop_items").select("id,kind,name,description,icon,price").eq("active",true).order("sort_order"),
    admin.from("profiles").select("total_coins,equipped_title,equipped_title_id,equipped_decoration,equipped_decoration_id").eq("id",user!.id).single(),
    admin.from("user_inventory").select("item_id").eq("user_id",user!.id)
   ]);
   if(ie)throw ie;if(pe)throw pe;if(oe)throw oe;
   return json({items:items||[],owned:(owned||[]).map(x=>x.item_id),profile:{totalCoins:p.total_coins,equippedTitle:p.equipped_title||"นักเดินทางหน้าใหม่",equippedTitleId:p.equipped_title_id,equippedDecoration:p.equipped_decoration,equippedDecorationId:p.equipped_decoration_id}});
  }
  if(path==="/api/shop"&&req.method==="POST"){
   const b=await req.json(),itemId=String(b.itemId||""),action=String(b.action||"");
   if(!/^[a-z0-9_-]{2,48}$/.test(itemId)||!["buy","equip"].includes(action))return fail("รายการร้านค้าไม่ถูกต้อง");
   const {data,error}=await admin.rpc(action==="buy"?"purchase_solomon_shop_item":"equip_solomon_shop_item",{p_user_id:user!.id,p_item_id:itemId});
   if(error)throw error;if(!data?.ok)return fail(data?.error||"ทำรายการไม่สำเร็จ",400);
   const {data:p,error:pe}=await admin.from("profiles").select("total_xp,total_coins,login_streak").eq("id",user!.id).single();if(pe)throw pe;
   return json({ok:true,stats:{totalXp:p.total_xp,totalCoins:p.total_coins,loginStreak:p.login_streak}});
  }
  if(path==="/api/checkin"&&req.method==="POST"){
   const {data,error}=await admin.rpc("claim_solomon_checkin",{p_user_id:user!.id});if(error)throw error;return json(data);
  }
  if(path.startsWith("/api/quests/")&&path.endsWith("/claim")&&req.method==="POST"){
   const questKey=path.split("/")[3];
   if(!questsForDate(bangkokDate()).some(q=>q.id===questKey))return fail("ภารกิจนี้ไม่ได้อยู่ในชุดของวันนี้",403);
   const {data,error}=await admin.rpc("claim_solomon_quest",{p_user_id:user!.id,p_quest_key:questKey});if(error)throw error;if(!data.ok)return fail(data.error||"รับรางวัลภารกิจไม่สำเร็จ",400);return json(data);
  }
  if(path==="/api/activity"&&req.method==="POST"){
   const b=await req.json();if(b.type!=="mood")return fail("กิจกรรมนี้ไม่รองรับ");
   const date=bangkokDate();
   const {data,error}=await admin.rpc("apply_solomon_reward",{p_user_id:user!.id,p_event_key:"mood:"+date,p_event_type:"mood_checkin",p_xp:5,p_coins:2,p_activity_type:"mood",p_amount:1});
   if(error)throw error;return json(data);
  }
  if(path==="/api/session/start"&&req.method==="POST"){
   const b=await req.json(),kind=String(b.type||""),minutes=Number(b.minutes);
   if(!["focus","calm"].includes(kind)||!Number.isInteger(minutes)||minutes<1||minutes>180)return fail("รูปแบบเวลาไม่ถูกต้อง");
   const {data,error}=await admin.from("activity_sessions").insert({user_id:user!.id,session_type:kind,target_seconds:minutes*60}).select("id").single();
   if(error)throw error;return json({sessionId:data.id,targetMinutes:minutes},201);
  }
  const sessionMatch=path.match(/^\/api\/session\/([0-9a-f-]+)\/(finish|cancel)$/i);
  if(sessionMatch&&req.method==="POST"){
   if(sessionMatch[2]==="cancel"){
    const {data,error}=await admin.from("activity_sessions").update({status:"abandoned"}).eq("id",sessionMatch[1]).eq("user_id",user!.id).eq("status","started").select("id").maybeSingle();
    if(error)throw error;return json({ok:true,cancelled:!!data});
   }
   const {data,error}=await admin.rpc("complete_solomon_session",{p_user_id:user!.id,p_session_id:sessionMatch[1]});if(error)throw error;if(!data.ok)return fail(data.error||"บันทึกช่วงกิจกรรมไม่สำเร็จ",400);return json(data);
  }
  // Leaderboards are intentionally served only by the dedicated solomon-leaderboard function.
  if(path==="/api/game/pool"&&(req.method==="GET"||req.method==="POST")){
   const b=req.method==="POST"?await req.json():{};
   const level=b.level||new URL(req.url).searchParams.get("level"),subject=b.subject||"all",difficulty=b.difficulty||"all",mode=b.mode||"star",examTrack=b.examTrack||"general",grade=b.grade||"all",topic=b.topic||"all";
   if(!["star","quiz"].includes(mode)||!selectionIsValid({level,subject,difficulty,examTrack,grade,topic}))return fail("ตัวเลือกสนามสอบ ระดับชั้น วิชา หรือหัวข้อย่อยไม่สัมพันธ์กัน");
   let q=admin.from("questions").select("id,q,opts,answer,subject,level,difficulty,exam_track,grade,topic,source_type,source_url,source_year,source_note,review_status").eq("level",level);if(level==="university")q=q.in("grade",gradesByLevel.university);if(subject!=="all")q=q.eq("subject",subject);if(difficulty!=="all")q=q.eq("difficulty",difficulty);if(mode==="quiz")q=q.eq("exam_track",examTrack).eq("review_status","approved");if(grade!=="all")q=q.eq("grade",grade);if(topic!=="all")q=q.eq("topic",topic);
   const {data,error}=await q;if(error)throw error;return json({count:(data||[]).filter((item:any)=>matchesQuestionSelection(item,{level,subject,difficulty,examTrack:mode==="quiz"?examTrack:undefined,grade,topic})).length});
  }
  if(path==="/api/mock/start"&&req.method==="POST"){
   const b=await req.json();
   const examTrack=String(b.examTrack||"general"),level=String(b.level||"secondary"),subject=String(b.subject||"all");
   const grade=String(b.grade||"all"),topic=String(b.topic||"all"),difficulty=String(b.difficulty||"all");
   const count=Number(b.count||30),durationMinutes=Number(b.durationMinutes||45),passPercent=Number(b.passPercent||60);
   if(!selectionIsValid({examTrack,level,subject,difficulty,grade,topic})||![10,20,30,50,100].includes(count)||![15,30,45,60,90,120].includes(durationMinutes)||![50,60,70,80].includes(passPercent))return fail("กรุณาตรวจสอบสนามสอบ ระดับชั้น วิชา หัวข้อย่อย จำนวนข้อ เวลา และเกณฑ์ผ่าน");
   let query=admin.from("questions").select("id,level,subject,difficulty,q,opts,answer,why,exam_source,exam_track,grade,grade_assignment,topic,source_type,source_url,source_year,source_note,review_status").eq("exam_track",examTrack).eq("level",level);
   if(level==="university")query=query.in("grade",gradesByLevel.university);
   if(subject!=="all")query=query.eq("subject",subject);
   if(grade!=="all")query=query.eq("grade",grade);
   if(topic!=="all")query=query.eq("topic",topic);
   if(difficulty!=="all")query=query.eq("difficulty",difficulty);
   query=query.eq("review_status","approved");
   const {data:rawPool,error}=await query;if(error)throw error;
   const pool=(rawPool||[]).filter((item:any)=>matchesQuestionSelection(item,{level,subject,difficulty,examTrack:mode==="quiz"?examTrack:undefined,grade,topic}));
   if(pool.length<count)return json({error:"คลังข้อสอบในตัวเลือกนี้มีไม่ถึงจำนวนที่เลือก",code:"MOCK_BANK_INSUFFICIENT",available:pool.length,requested:count,hint:"ลองเลือกทุกชั้นปี/ทุกหัวข้อ หรือจำนวนข้อน้อยลง และตรวจสอบ Migration 014–015"},409);
   const shuffled=[...pool];for(let i=shuffled.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[shuffled[i],shuffled[j]]=[shuffled[j],shuffled[i]];}const selected=shuffled.slice(0,count);
   const startedAt=new Date(),endsAt=new Date(startedAt.getTime()+durationMinutes*60000);
   const snapshot=selected.map((q:any)=>({id:q.id,level:q.level,subject:q.subject,difficulty:q.difficulty,grade:q.grade||null,gradeAssignment:q.grade_assignment||"difficulty_estimate",topic:q.topic||null,q:q.q,opts:q.opts,answer:q.answer,why:q.why,examTrack:q.exam_track,examSource:q.exam_source||"โจทย์ฝึก Solomon",sourceType:q.source_type||"generated_practice",sourceUrl:q.source_url||null,sourceYear:q.source_year||null,sourceNote:q.source_note||null,reviewStatus:q.review_status||"needs_review"}));
   const {data:attempt,error:insertError}=await admin.from("mock_exam_attempts").insert({
    user_id:user!.id,exam_track:examTrack,level,subject,question_ids:selected.map((q:any)=>q.id),question_snapshot:snapshot,
    question_count:count,duration_seconds:durationMinutes*60,pass_percent:passPercent,started_at:startedAt.toISOString(),ends_at:endsAt.toISOString()
   }).select("id,started_at,ends_at,question_count,pass_percent").single();
   if(insertError)throw insertError;
   return json({attemptId:attempt.id,startedAt:attempt.started_at,endsAt:attempt.ends_at,total:attempt.question_count,passPercent:attempt.pass_percent,examTrack,questions:snapshot.map((q:any)=>({id:q.id,q:q.q,opts:q.opts,subject:q.subject,difficulty:q.difficulty,level:q.level,grade:q.grade,gradeAssignment:q.gradeAssignment,topic:q.topic,examTrack:q.examTrack,sourceType:q.sourceType,sourceUrl:q.sourceUrl,sourceYear:q.sourceYear,sourceNote:q.sourceNote,examSource:q.examSource,reviewStatus:q.reviewStatus}))},201);
  }
  const mockMatch=path.match(/^\/api\/mock\/([0-9a-f-]+)(?:\/(submit))?$/i);
  if(mockMatch&&req.method==="GET"&&!mockMatch[2]){
   const {data:attempt,error}=await admin.from("mock_exam_attempts").select("*").eq("id",mockMatch[1]).eq("user_id",user!.id).single();
   if(error||!attempt)return fail("ไม่พบข้อสอบจำลองนี้",404);
   if(attempt.submitted_at)return json({completed:true,score:attempt.score_percent,passed:attempt.passed,certificateCode:attempt.certificate_code,submittedAt:attempt.submitted_at});
   const snapshot=attempt.question_snapshot as any[];
   return json({completed:false,attemptId:attempt.id,examTrack:attempt.exam_track,level:attempt.level,subject:attempt.subject,startedAt:attempt.started_at,endsAt:attempt.ends_at,total:attempt.question_count,passPercent:attempt.pass_percent,questions:snapshot.map((q:any)=>({id:q.id,q:q.q,opts:q.opts,subject:q.subject,difficulty:q.difficulty,level:q.level,grade:q.grade,gradeAssignment:q.gradeAssignment,topic:q.topic,examTrack:q.examTrack,sourceType:q.sourceType,sourceUrl:q.sourceUrl,sourceYear:q.sourceYear,sourceNote:q.sourceNote,reviewStatus:q.reviewStatus}))});
  }
  if(mockMatch&&req.method==="POST"&&mockMatch[2]==="submit"){
   const body=await req.json();
   const {data:attempt,error}=await admin.from("mock_exam_attempts").select("*").eq("id",mockMatch[1]).eq("user_id",user!.id).single();
   if(error||!attempt)return fail("ไม่พบข้อสอบจำลองนี้",404);
   if(attempt.submitted_at)return fail("ข้อสอบชุดนี้ถูกส่งคำตอบไปแล้ว",409);
   const snapshot=attempt.question_snapshot as any[],submitted=Array.isArray(body.answers)?body.answers:[];
   const timedOut=new Date(attempt.ends_at).getTime()<Date.now();
   const answerMap=new Map<string,number>((timedOut?[]:submitted).map((a:any)=>[String(a.questionId),Number(a.choiceIndex)] as [string,number]));
   let correct=0;
   const details=snapshot.map((q:any)=>{
    const choice=answerMap.get(q.id),valid=typeof choice==="number"&&Number.isInteger(choice)&&choice>=0&&choice<q.opts.length;
    const isCorrect=valid&&choice===q.answer;if(isCorrect)correct++;
    return {questionId:q.id,choiceIndex:valid?choice:null,correct:isCorrect,correctIndex:q.answer,correctAnswer:q.opts[q.answer],explanation:q.why};
   });
   const score=Number((correct/snapshot.length*100).toFixed(2)),passed=score>=attempt.pass_percent;
   const certificateCode=passed?"SOL-"+new Date().toISOString().slice(0,10).replace(/-/g,"")+"-"+crypto.randomUUID().slice(0,8).toUpperCase():null;
   const submittedAt=new Date().toISOString();
   const {error:updateError}=await admin.from("mock_exam_attempts").update({answers:details,submitted_at:submittedAt,correct_count:correct,score_percent:score,passed,certificate_code:certificateCode}).eq("id",attempt.id).is("submitted_at",null);
   if(updateError)throw updateError;
   let reward={xpEarned:0,coinsEarned:0};
   const xpEarned=correct*3+(passed?50:10),coinsEarned=correct*1+(passed?30:5);
   const {data:rewardData,error:rewardError}=await admin.rpc("apply_solomon_reward",{p_user_id:user!.id,p_event_key:"mock-exam:"+attempt.id,p_event_type:"mock_exam_completed",p_xp:xpEarned,p_coins:coinsEarned,p_activity_type:"quiz_completed",p_amount:correct});
   if(rewardError)throw rewardError;
   reward={xpEarned:rewardData?.xpEarned||0,coinsEarned:rewardData?.coinsEarned||0};
   return json({attemptId:attempt.id,examTrack:attempt.exam_track,level:attempt.level,subject:attempt.subject,correct,total:snapshot.length,scorePercent:score,passPercent:attempt.pass_percent,passed,certificateCode,submittedAt,timedOut,details,reward});
  }
  const certificateMatch=path.match(/^\/api\/certificates\/([A-Z0-9-]+)$/i);
  if(certificateMatch&&req.method==="GET"){
   const {data:cert,error}=await admin.from("mock_exam_attempts").select("user_id,certificate_code,exam_track,level,question_count,correct_count,score_percent,pass_percent,submitted_at,passed").eq("certificate_code",certificateMatch[1]).eq("passed",true).single();
   if(error||!cert)return fail("ไม่พบใบประกาศหรือรหัสไม่ถูกต้อง",404);
   const {data:profile}=await admin.from("profiles").select("display_name").eq("id",cert.user_id).maybeSingle();
   return json({valid:true,certificateCode:cert.certificate_code,name:profile?.display_name||"ผู้เข้าสอบ",examTrack:cert.exam_track,level:cert.level,total:cert.question_count,correct:cert.correct_count,scorePercent:cert.score_percent,passPercent:cert.pass_percent,issuedAt:cert.submitted_at});
  }
  if(path==="/api/game/start"&&req.method==="POST"){
   const b=await req.json();const {level,subject="all",difficulty="all",grade="all",topic="all",count=5,mode="star",examTrack="general"}=b;
   const examTracks=["general","posn","highschool","university"];
   if(!["star","quiz"].includes(mode)||!selectionIsValid({level,subject,difficulty,grade,topic,examTrack})||![5,10,15,20,30,50].includes(Number(count))||(mode==="star"&&examTrack!=="general"))return fail("กรุณาเลือกระดับ วิชา ชั้นเรียน หัวข้อย่อย ความยาก และสนามสอบให้สัมพันธ์กัน");
   let q=admin.from("questions").select("*").eq("level",level);if(level==="university")q=q.in("grade",gradesByLevel.university);if(subject!=="all")q=q.eq("subject",subject);if(difficulty!=="all")q=q.eq("difficulty",difficulty);if(mode==="quiz")q=q.eq("exam_track",examTrack).eq("review_status","approved");if(grade!=="all")q=q.eq("grade",grade);if(topic!=="all")q=q.eq("topic",topic);
   const {data:rawPool,error}=await q;if(error)throw error;const pool=(rawPool||[]).filter((item:any)=>matchesQuestionSelection(item,{level,subject,difficulty,examTrack:mode==="quiz"?examTrack:undefined,grade,topic}));if(!pool.length)return json({error:"ไม่พบโจทย์ที่ผ่านการตรวจโครงสร้างในตัวเลือกนี้",code:"QUESTION_BANK_EMPTY",hint:"ตรวจสอบ Migration 014–015 และข้อมูลในตาราง questions",level,subject,difficulty,examTrack,count:0},404);
   const shuffled=[...pool];for(let i=shuffled.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[shuffled[i],shuffled[j]]=[shuffled[j],shuffled[i]];}const selected=shuffled.slice(0,Number(count));
   const {data:round,error:re}=await admin.from("game_rounds").insert({user_id:user!.id,questions:selected,level,subject,difficulty,game_type:mode,exam_track:examTrack}).select("id").single();if(re)throw re;
   return json({roundId:round.id,mode,examTrack,questions:selected.map((x:any)=>({id:x.id,q:x.q,opts:x.opts,level:x.level,grade:x.grade||null,gradeAssignment:x.grade_assignment||"difficulty_estimate",topic:x.topic||null,difficulty:x.difficulty,subject:x.subject,examTrack:x.exam_track,examSource:x.exam_source||"โจทย์ฝึก Solomon",sourceType:x.source_type||"generated_practice",sourceUrl:x.source_url||null,sourceYear:x.source_year||null,sourceNote:x.source_note||null,reviewStatus:x.review_status||"needs_review"})),total:selected.length,level,subject,difficulty});
  }
  const match=path.match(/^\/api\/game\/([0-9a-f-]+)\/(answer|finish)$/i);
  if(match&&req.method==="POST"){
   const [,id,action]=match;const {data:r,error}=await admin.from("game_rounds").select("*").eq("id",id).eq("user_id",user!.id).gt("expires_at",new Date().toISOString()).single();
   if(error||!r)return fail("ไม่พบรอบเกมนี้หรือรอบหมดเวลาแล้ว",404);
   const qs=r.questions as any[],answers=r.answers as any[];
   if(action==="answer"){
    const b=await req.json(),q=qs[answers.length];if(!q||b.questionId!==q.id)return fail("ลำดับคำถามไม่ถูกต้อง",409);
    const choice=Number(b.choiceIndex);if(!Number.isInteger(choice)||choice<0||choice>=q.opts.length)return fail("ตัวเลือกไม่ถูกต้อง");
    const correct=choice===q.answer;answers.push({correct,choiceIndex:choice});
    const {error:ue}=await admin.from("game_rounds").update({answers}).eq("id",id);if(ue)throw ue;
    let streak=r.streak_at_start;for(const a of answers)streak=a.correct?streak+1:0;
    let stars=r.game_type==="star"&&correct?({easy:1,medium:2,hard:3}[q.difficulty]||2):0;if(r.game_type==="star"&&correct&&streak%3===0)stars+=2;if(r.game_type==="star"&&correct&&streak%5===0)stars+=3;
    let xpEarned=0,coinsEarned=0,rewardStats=null;
    if(correct){
     if(r.game_type==="quiz"){
      const base={easy:{xp:5,coins:2},medium:{xp:10,coins:4},hard:{xp:20,coins:10}}[q.difficulty]||{xp:5,coins:2};
      const examBonus=r.exam_track&&r.exam_track!=="general"?{xp:3,coins:2}:{xp:0,coins:0};
      xpEarned=base.xp+examBonus.xp+(streak>0&&streak%3===0?5:0);
      coinsEarned=base.coins+examBonus.coins+(streak>0&&streak%5===0?3:0);
     }else{
      xpEarned=5+(streak>0&&streak%3===0?5:0);
      coinsEarned=2+(streak>0&&streak%5===0?3:0);
     }
     const {data:reward,error:rewardError}=await admin.rpc("apply_solomon_reward",{p_user_id:user!.id,p_event_key:"answer:"+id+":"+answers.length,p_event_type:r.game_type+"_answer",p_xp:xpEarned,p_coins:coinsEarned,p_activity_type:r.game_type==="quiz"?"quiz_correct":null,p_amount:r.game_type==="quiz"?1:0});
     if(rewardError)throw rewardError;rewardStats=reward?.stats;
     if(reward&&!reward.applied){xpEarned=0;coinsEarned=0;}
    }
    return json({questionId:q.id,correct,correctIndex:q.answer,correctAnswer:q.opts[q.answer],explanation:q.why,starsEarned:stars,streak,answered:answers.length,total:qs.length,isLast:answers.length===qs.length,xpEarned,coinsEarned,stats:rewardStats});
   }
   if(answers.length!==qs.length)return fail("กรุณาตอบคำถามให้ครบก่อนสรุปรอบ",409);
   let streak=r.streak_at_start,stars=0,best=0;for(let i=0;i<answers.length;i++){if(answers[i].correct){streak++;best=Math.max(best,streak);if(r.game_type==="star"){stars+=({easy:1,medium:2,hard:3}[qs[i].difficulty]||2);if(streak%3===0)stars+=2;if(streak%5===0)stars+=3;}}else streak=0;}
   const correct=answers.filter(a=>a.correct).length;
   const quizDifficultyBonus=r.game_type==="quiz"?qs.reduce((sum:number,q:any,i:number)=>sum+(answers[i]?.correct?({easy:2,medium:5,hard:10}[q.difficulty]||2):0),0):0;
   const finishXp=r.game_type==="quiz"?(correct===qs.length?20:10)+quizDifficultyBonus:10;
   const finishCoins=r.game_type==="quiz"?(correct===qs.length?10:5)+Math.round(quizDifficultyBonus/2):5;
   const {data:finishReward,error:finishRewardError}=await admin.rpc("apply_solomon_reward",{p_user_id:user!.id,p_event_key:"round-finish:"+id,p_event_type:r.game_type+"_finish",p_xp:finishXp,p_coins:finishCoins,p_activity_type:r.game_type==="quiz"?"quiz_completed":"game_completed",p_amount:1});
   if(finishRewardError)throw finishRewardError;
   const {data:p,error:pe}=await admin.from("profiles").select("*").eq("id",user!.id).single();if(pe)throw pe;
   const {data:updated,error:up}=await admin.from("profiles").update({total_stars:p.total_stars+stars,current_streak:streak,best_streak:Math.max(p.best_streak,best),total_games:p.total_games+(r.game_type==="star"?1:0),total_correct:p.total_correct+correct,total_questions:p.total_questions+qs.length}).eq("id",user!.id).select("*").single();if(up)throw up;
   if(r.game_type==="star"){
     const {error:se}=await admin.from("score_events").insert({user_id:user!.id,stars,level:r.level,subject:r.subject,difficulty:r.difficulty,correct,total:qs.length});if(se)throw se;
   }
   await admin.from("game_rounds").delete().eq("id",id);
   return json({mode:r.game_type,correct,total:qs.length,starsEarned:stars,xpEarned:finishReward?.xpEarned||0,coinsEarned:finishReward?.coinsEarned||0,won:correct>=Math.ceil(qs.length*.8),stats:{totalStars:updated.total_stars,currentStreak:streak,bestStreak:Math.max(updated.best_streak,best),games:updated.total_games,totalXp:updated.total_xp,totalCoins:updated.total_coins,level:levelForXp(Number(updated.total_xp)),loginStreak:updated.login_streak}});
  }
  console.warn("API route not found",{method:req.method,path,search:requestUrl.search});
  return json({error:"ไม่พบ API ที่ร้องขอ",method:req.method,path,available:["/api/health","/api/daily","/api/checkin","/api/quests/:id/claim","/api/shop"]},404);
 }catch(e){console.error("Solomon API error",e);const err=e as any;return json({error:"ระบบขัดข้องชั่วคราว กรุณาตรวจสอบการตั้งค่าฐานข้อมูล",code:err?.code||"SERVER_ERROR",details:err?.message||String(e)},500);}
});
