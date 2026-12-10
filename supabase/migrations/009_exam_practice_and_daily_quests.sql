-- Solomon 5.11: exam-style practice bank and expanded date-rotating daily missions.
-- Questions below are newly authored practice questions aligned to common exam skills,
-- not copied from official or copyrighted past papers.

alter table public.questions
  add column if not exists exam_track text not null default 'general',
  add column if not exists exam_source text not null default 'Solomon practice';

alter table public.game_rounds
  add column if not exists exam_track text not null default 'general';

create index if not exists questions_exam_filter_idx
  on public.questions(level, exam_track, subject, difficulty);

insert into public.questions(id,level,subject,difficulty,q,opts,answer,why,exam_track,exam_source) values
('exam-posn-math-001','secondary','math','hard','กำหนดให้จำนวนจริง x,y เป็นไปตาม x²+y²=25 และ xy=12 แล้ว |x−y| มีค่าเท่าใด?','["1","√1","√13","7"]'::jsonb,1,'ใช้ (x−y)²=x²+y²−2xy=25−24=1 ดังนั้น |x−y|=1','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-posn-math-002','secondary','math','hard','ถ้า a,b เป็นรากของสมการ t²−5t+3=0 แล้ว a²+b² มีค่าเท่าใด?','["13","19","25","31"]'::jsonb,1,'จากสูตรเวียตา a+b=5 และ ab=3 ดังนั้น a²+b²=(a+b)²−2ab=25−6=19','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-posn-math-003','secondary','math','hard','จำนวนเต็มบวก n ที่ทำให้ n หาร 84 ลงตัวและ n เป็นกำลังสองสมบูรณ์ มีทั้งหมดกี่ค่า?','["2","3","4","6"]'::jsonb,1,'84=2²×3×7 เลือกเลขชี้กำลังของ 2 ได้ 0 หรือ 2 ส่วน 3 และ 7 ต้องมีเลขชี้กำลัง 0 จึงได้ 2 ค่า คือ 1 และ 4','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-posn-sci-004','secondary','science','hard','วัตถุมวล 2 kg เคลื่อนที่จากหยุดนิ่งด้วยความเร่งคงที่ 3 m/s² เป็นเวลา 4 s งานสุทธิที่กระทำต่อวัตถุเท่าใด?','["24 J","48 J","72 J","96 J"]'::jsonb,2,'ความเร็วปลาย v=at=12 m/s และงานสุทธิเท่ากับการเปลี่ยนพลังงานจลน์ ½mv²=½×2×144=144 J','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-posn-sci-005','secondary','science','hard','สารละลายกรดอ่อน HA มี Ka=1×10⁻⁵ mol/L และความเข้มข้นเริ่มต้น 0.1 mol/L โดยประมาณ pH ใกล้ค่าใด?','["2","3","4","5"]'::jsonb,1,'สำหรับกรดอ่อน [H+]≈√(KaC)=√(10⁻⁶)=10⁻³ M ดังนั้น pH≈3','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-posn-sci-006','secondary','science','hard','ในประชากรสมดุลฮาร์ดี–ไวน์เบิร์ก หากความถี่ของลักษณะด้อย aa เท่ากับ 0.09 ความถี่ของพาหะ Aa เท่ากับเท่าใด?','["0.21","0.42","0.49","0.70"]'::jsonb,1,'q²=0.09 จึง q=0.3 และ p=0.7 ความถี่พาหะ 2pq=2(0.7)(0.3)=0.42','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-posn-sci-007','secondary','science','medium','ข้อใดอธิบายบทบาทของเอนไซม์ได้ถูกต้องที่สุด?','["เพิ่มพลังงานอิสระของผลิตภัณฑ์","ลดพลังงานก่อกัมมันต์ของปฏิกิริยา","ทำให้สมดุลเคมีเปลี่ยนไปเสมอ","ถูกใช้หมดไปในปฏิกิริยา"]'::jsonb,1,'เอนไซม์ช่วยลดพลังงานก่อกัมมันต์ จึงเพิ่มอัตราปฏิกิริยาโดยไม่ถูกใช้หมดไป','posn','โจทย์ฝึกแนวคัดเลือกโอลิมปิกวิชาการ จัดทำใหม่'),
('exam-high-math-008','secondary','math','medium','กำหนด f(x)=2x²−8x+5 ค่าต่ำสุดของ f(x) เท่ากับเท่าใด?','["−5","−3","−1","1"]'::jsonb,1,'จุดยอดอยู่ที่ x=−b/(2a)=2 แทนค่าได้ 8−16+5=−3','highschool','โจทย์ฝึกแนวข้อสอบคัดเลือกเข้ามัธยมปลาย จัดทำใหม่'),
('exam-high-math-009','secondary','math','hard','ถ้า log₂(x−1)+log₂(x+1)=3 แล้ว x มีค่าเท่าใด?','["2","3","4","5"]'::jsonb,1,'รวมลอการิทึมได้ log₂(x²−1)=3 จึง x²−1=8 และ x=3 ตามเงื่อนไข x>1','highschool','โจทย์ฝึกแนวข้อสอบคัดเลือกเข้ามัธยมปลาย จัดทำใหม่'),
('exam-high-sci-010','secondary','science','medium','ตัวต้านทาน 6 Ω และ 3 Ω ต่อขนานกัน ความต้านทานรวมเท่าใด?','["1 Ω","2 Ω","3 Ω","9 Ω"]'::jsonb,1,'1/R=1/6+1/3=3/6 จึง R=2 Ω','highschool','โจทย์ฝึกแนวข้อสอบคัดเลือกเข้ามัธยมปลาย จัดทำใหม่'),
('exam-high-sci-011','secondary','science','hard','วัตถุถูกโยนขึ้นในแนวดิ่งด้วยความเร็วต้น 20 m/s หาก g=10 m/s² เวลาที่ใช้จนถึงจุดสูงสุดเป็นเท่าใด?','["1 s","2 s","3 s","4 s"]'::jsonb,1,'ที่จุดสูงสุด v=0 ใช้ v=u−gt จึง t=u/g=20/10=2 s','highschool','โจทย์ฝึกแนวข้อสอบคัดเลือกเข้ามัธยมปลาย จัดทำใหม่'),
('exam-high-thai-012','secondary','thai','medium','ข้อใดเป็นใจความสำคัญของข้อความ “การอ่านอย่างสม่ำเสมอช่วยเพิ่มคลังคำ ฝึกสมาธิ และทำให้เข้าใจมุมมองที่หลากหลาย”','["การอ่านใช้เวลามาก","การอ่านมีประโยชน์หลายด้าน","ทุกคนต้องอ่านนิยาย","การอ่านช่วยจำคำศัพท์เท่านั้น"]'::jsonb,1,'ข้อความกล่าวถึงประโยชน์หลายประการของการอ่าน จึงเป็นใจความสำคัญ','highschool','โจทย์ฝึกแนวข้อสอบคัดเลือกเข้ามัธยมปลาย จัดทำใหม่'),
('exam-uni-math-013','university','math','hard','ให้ A เป็นเมทริกซ์ [[1,2],[3,4]] แล้ว det(A) มีค่าเท่าใด?','["−2","−1","2","10"]'::jsonb,0,'ดีเทอร์มิแนนต์เท่ากับ 1×4−2×3=−2','university','โจทย์ฝึกแนวสอบเข้ามหาวิทยาลัย จัดทำใหม่'),
('exam-uni-math-014','university','math','hard','ถ้า f(x)=x³−3x²+2 แล้ว f\u0027(2) มีค่าเท่าใด?','["0","2","4","6"]'::jsonb,0,'อนุพันธ์ f\u0027(x)=3x²−6x แทน x=2 ได้ 12−12=0','university','โจทย์ฝึกแนวสอบเข้ามหาวิทยาลัย จัดทำใหม่'),
('exam-uni-sci-015','university','science','hard','คลื่นมีความถี่ 50 Hz และความยาวคลื่น 0.8 m อัตราเร็วคลื่นเท่าใด?','["20 m/s","40 m/s","50 m/s","62.5 m/s"]'::jsonb,1,'อัตราเร็วคลื่น v=fλ=50×0.8=40 m/s','university','โจทย์ฝึกแนวสอบเข้ามหาวิทยาลัย จัดทำใหม่'),
('exam-uni-sci-016','university','science','medium','สารละลายบัฟเฟอร์มีหน้าที่สำคัญอย่างไร?','["เร่งการระเหย","ต้านทานการเปลี่ยนแปลง pH เมื่อเติมกรดหรือเบสเล็กน้อย","ทำให้สารทุกชนิดเป็นกลาง","เพิ่มอุณหภูมิของสารละลาย"]'::jsonb,1,'บัฟเฟอร์ช่วยรักษา pH ให้เปลี่ยนแปลงน้อยเมื่อเติมกรดหรือเบสปริมาณเล็กน้อย','university','โจทย์ฝึกแนวสอบเข้ามหาวิทยาลัย จัดทำใหม่')
on conflict(id) do update set level=excluded.level,subject=excluded.subject,difficulty=excluded.difficulty,q=excluded.q,opts=excluded.opts,answer=excluded.answer,why=excluded.why,exam_track=excluded.exam_track,exam_source=excluded.exam_source;

-- Expand the date-based mission pool. The API selects three stable missions per Bangkok calendar day.
create or replace function public.claim_solomon_quest(p_user_id uuid,p_quest_key text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles%rowtype;
  v_activity public.daily_activity%rowtype;
  v_date date := (now() at time zone 'Asia/Bangkok')::date;
  v_progress integer := 0;
  v_target integer := 1;
  v_xp integer := 0;
  v_coins integer := 0;
  v_claimed uuid;
begin
  select * into v_profile from public.profiles where id=p_user_id for update;
  if not found then raise exception 'Profile not found'; end if;
  select * into v_activity from public.daily_activity where user_id=p_user_id and activity_date=v_date;

  case p_quest_key
    when 'focus_25' then v_progress:=coalesce(v_activity.focus_minutes,0);v_target:=25;v_xp:=20;v_coins:=10;
    when 'focus_45' then v_progress:=coalesce(v_activity.focus_minutes,0);v_target:=45;v_xp:=45;v_coins:=22;
    when 'calm_10' then v_progress:=coalesce(v_activity.calm_minutes,0);v_target:=10;v_xp:=15;v_coins:=8;
    when 'calm_20' then v_progress:=coalesce(v_activity.calm_minutes,0);v_target:=20;v_xp:=30;v_coins:=15;
    when 'quiz_5' then v_progress:=coalesce(v_activity.quiz_correct,0);v_target:=5;v_xp:=20;v_coins:=10;
    when 'exam_10' then v_progress:=coalesce(v_activity.quiz_correct,0);v_target:=10;v_xp:=55;v_coins:=28;
    when 'game_1' then v_progress:=coalesce(v_activity.game_rounds_completed,0);v_target:=1;v_xp:=15;v_coins:=10;
    when 'game_2' then v_progress:=coalesce(v_activity.game_rounds_completed,0);v_target:=2;v_xp:=30;v_coins:=18;
    when 'mood_1' then v_progress:=coalesce(v_activity.mood_entries,0);v_target:=1;v_xp:=10;v_coins:=5;
    else return jsonb_build_object('ok',false,'error','ไม่พบภารกิจนี้');
  end case;

  if v_progress<v_target then
    return jsonb_build_object('ok',false,'error','ยังทำภารกิจไม่สำเร็จ','progress',v_progress,'target',v_target);
  end if;
  insert into public.daily_quest_claims(user_id,quest_date,quest_key,xp,coins)
  values(p_user_id,v_date,p_quest_key,v_xp,v_coins)
  on conflict(user_id,quest_date,quest_key) do nothing returning user_id into v_claimed;
  if v_claimed is null then
    select * into v_profile from public.profiles where id=p_user_id;
    return jsonb_build_object('ok',true,'applied',false,'xpEarned',0,'coinsEarned',0,
      'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
        'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1));
  end if;
  insert into public.reward_events(user_id,event_key,event_type,xp,coins)
  values(p_user_id,'quest:'||v_date::text||':'||p_quest_key,'daily_quest',v_xp,v_coins)
  on conflict(user_id,event_key) do nothing;
  update public.profiles set total_xp=total_xp+v_xp,total_coins=total_coins+v_coins
  where id=p_user_id returning * into v_profile;
  return jsonb_build_object('ok',true,'applied',true,'quest',p_quest_key,
    'xpEarned',v_xp,'coinsEarned',v_coins,
    'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
      'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1));
end;
$$;
revoke all on function public.claim_solomon_quest(uuid,text) from public,anon,authenticated;
grant execute on function public.claim_solomon_quest(uuid,text) to service_role;
