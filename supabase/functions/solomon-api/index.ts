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
const subjects=["math","science","english","iq","all"];
const difficulties=["easy","medium","hard","all"];
Deno.serve(async req=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 const path=new URL(req.url).searchParams.get("path")||"/";
 try {
  if(path==="/api/health"&&req.method==="GET") return json({ok:true,service:"Solomon Supabase",version:"5.0.0",database:"connected"});
  if(path==="/api/auth/register"&&req.method==="POST"){
   const b=await req.json(); const email=String(b.email||"").trim().toLowerCase(); const password=String(b.password||"");
   if(!/^\S+@\S+\.\S+$/.test(email)||password.length<8||password.length>128)return fail("กรุณาตรวจสอบอีเมลและรหัสผ่าน (อย่างน้อย 8 ตัวอักษร)");
   const {data,error}=await authClient.auth.signUp({email,password,options:{data:{display_name:String(b.name||email.split("@")[0]).slice(0,30)}}});
   if(error)return fail(error.message,400); if(!data.session)return fail("สมัครสำเร็จแล้ว กรุณายืนยันอีเมลก่อนเข้าสู่ระบบ",202);
   return json({token:data.session.access_token,user:{id:data.user.id,email:data.user.email,name:data.user.user_metadata.display_name,stats:{}}},201);
  }
  if(path==="/api/auth/login"&&req.method==="POST"){
   const b=await req.json(); const {data,error}=await authClient.auth.signInWithPassword({email:String(b.email||"").trim().toLowerCase(),password:String(b.password||"")});
   if(error||!data.session)return fail("อีเมลหรือรหัสผ่านไม่ถูกต้อง",401);
   const {data:p}=await admin.from("profiles").select("*").eq("id",data.user.id).maybeSingle();
   return json({token:data.session.access_token,user:{id:data.user.id,email:data.user.email,name:p?.display_name||data.user.email,stats:p||{}}});
  }
  const token=req.headers.get("authorization")?.replace(/^Bearer\s+/i,"");
  const {data:{user},error:authError}=await authClient.auth.getUser(token||"");
  const protectedPath=path.startsWith("/api/game/")||path==="/api/me"||path==="/api/auth/logout";
  if(protectedPath&&(!user||authError))return fail("กรุณาเข้าสู่ระบบก่อนใช้งาน",401);
  if(path==="/api/auth/logout"&&req.method==="POST")return json({ok:true});
  if(path==="/api/me"&&req.method==="GET"){
   const {data:p}=await admin.from("profiles").select("*").eq("id",user!.id).single();
   return json({user:{id:user!.id,email:user!.email,name:p.display_name,stats:p}});
  }
  if(path==="/api/leaderboard"&&req.method==="GET"){
   const period=new URL(req.url).searchParams.get("period")==="weekly"?"weekly":"alltime";
   let q=admin.from("profiles").select("id,display_name,total_stars,current_streak,best_streak,total_games,total_correct,total_questions").order("total_stars",{ascending:false}).limit(100);
   const {data,error}=await q;if(error)throw error;
   return json({period,entries:(data||[]).map((p:any,i:number)=>({rank:i+1,userId:p.id,name:p.display_name,stars:p.total_stars,points:p.total_stars,games:p.total_games,correct:p.total_correct,total:p.total_questions}))});
  }
  if(path==="/api/game/pool"&&req.method==="GET"){
   const u=new URL(req.url),level=u.searchParams.get("level"),subject=u.searchParams.get("subject")||"all",difficulty=u.searchParams.get("difficulty")||"all";
   if(!levels.includes(level||"")||!subjects.includes(subject)||!difficulties.includes(difficulty))return fail("ตัวเลือกเกมไม่ถูกต้อง");
   let q=admin.from("questions").select("id").eq("level",level);if(subject!=="all")q=q.eq("subject",subject);if(difficulty!=="all")q=q.eq("difficulty",difficulty);
   const {data,error}=await q;if(error)throw error;return json({count:data.length});
  }
  if(path==="/api/game/start"&&req.method==="POST"){
   const b=await req.json();const {level,subject="all",difficulty="all",count=5}=b;
   if(!levels.includes(level)||!subjects.includes(subject)||!difficulties.includes(difficulty)||![5,10,15].includes(Number(count)))return fail("กรุณาเลือกระดับ วิชา ความยาก และจำนวนข้อให้ถูกต้อง");
   let q=admin.from("questions").select("*").eq("level",level);if(subject!=="all")q=q.eq("subject",subject);if(difficulty!=="all")q=q.eq("difficulty",difficulty);
   const {data:pool,error}=await q;if(error)throw error;if(!pool?.length)return fail("ไม่มีโจทย์ในตัวเลือกนี้",404);
   const selected=pool.sort(()=>Math.random()-.5).slice(0,Number(count));
   const {data:round,error:re}=await admin.from("game_rounds").insert({user_id:user!.id,questions:selected,level,subject,difficulty}).select("id").single();if(re)throw re;
   return json({roundId:round.id,questions:selected.map((x:any)=>({id:x.id,q:x.q,opts:x.opts,difficulty:x.difficulty,subject:x.subject})),total:selected.length,level,subject,difficulty});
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
    let stars=correct?({easy:1,medium:2,hard:3}[q.difficulty]||2):0;if(correct&&streak%3===0)stars+=2;if(correct&&streak%5===0)stars+=3;
    return json({questionId:q.id,correct,correctIndex:q.answer,correctAnswer:q.opts[q.answer],explanation:q.why,starsEarned:stars,streak,answered:answers.length,total:qs.length,isLast:answers.length===qs.length});
   }
   if(answers.length!==qs.length)return fail("กรุณาตอบคำถามให้ครบก่อนสรุปรอบ",409);
   let streak=r.streak_at_start,stars=0,best=0;for(let i=0;i<answers.length;i++){if(answers[i].correct){streak++;best=Math.max(best,streak);stars+=({easy:1,medium:2,hard:3}[qs[i].difficulty]||2);if(streak%3===0)stars+=2;if(streak%5===0)stars+=3;}else streak=0;}
   const correct=answers.filter(a=>a.correct).length;
   const {data:p,error:pe}=await admin.from("profiles").select("*").eq("id",user!.id).single();if(pe)throw pe;
   const {error:up}=await admin.from("profiles").update({total_stars:p.total_stars+stars,current_streak:streak,best_streak:Math.max(p.best_streak,best),total_games:p.total_games+1,total_correct:p.total_correct+correct,total_questions:p.total_questions+qs.length}).eq("id",user!.id);if(up)throw up;
   const {error:se}=await admin.from("score_events").insert({user_id:user!.id,stars,level:r.level,subject:r.subject,difficulty:r.difficulty,correct,total:qs.length});if(se)throw se;
   await admin.from("game_rounds").delete().eq("id",id);
   return json({correct,total:qs.length,starsEarned:stars,won:correct>=Math.ceil(qs.length*.8),stats:{totalStars:p.total_stars+stars,currentStreak:streak,bestStreak:Math.max(p.best_streak,best)}});
  }
  return fail("ไม่พบ API ที่ร้องขอ",404);
 }catch(e){console.error(e);return fail("ระบบขัดข้องชั่วคราว กรุณาลองใหม่",500);}
});
