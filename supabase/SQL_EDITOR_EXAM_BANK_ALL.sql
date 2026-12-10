-- Solomon Exam Bank upgrade (migration 014)
-- Run after migrations 001-005. Safe to run more than once.
begin;

alter table public.questions
  add column if not exists exam_track text not null default 'general',
  add column if not exists grade text,
  add column if not exists grade_assignment text not null default 'difficulty_estimate',
  add column if not exists topic text not null default 'other',
  add column if not exists exam_source text not null default 'โจทย์ฝึก Solomon',
  add column if not exists source_type text not null default 'generated_practice',
  add column if not exists source_url text,
  add column if not exists source_year integer,
  add column if not exists source_note text,
  add column if not exists review_status text not null default 'needs_review',
  add column if not exists updated_at timestamptz not null default now();

-- Legacy rows have reliable subject/level from the original seed, but no topic evidence.
-- Keep them in their original subject and mark their topic for review instead of guessing.
update public.questions
set topic = 'other',
    review_status = 'needs_review',
    source_type = 'generated_practice',
    exam_track = 'general',
    updated_at = now()
where topic is null or btrim(topic) = '';

alter table public.questions drop constraint if exists questions_exam_track_check;
alter table public.questions add constraint questions_exam_track_check
  check (exam_track in ('general','highschool','posn','university'));
alter table public.questions drop constraint if exists questions_grade_assignment_check;
alter table public.questions add constraint questions_grade_assignment_check
  check (grade_assignment in ('explicit','difficulty_estimate','unspecified'));
alter table public.questions drop constraint if exists questions_source_type_check;
alter table public.questions add constraint questions_source_type_check
  check (source_type in ('official_verified','adapted_with_source','generated_practice'));
alter table public.questions drop constraint if exists questions_review_status_check;
alter table public.questions add constraint questions_review_status_check
  check (review_status in ('approved','needs_review','rejected'));
alter table public.questions drop constraint if exists questions_grade_check;
alter table public.questions add constraint questions_grade_check
  check (
    grade is null or
    (level='primary' and grade in ('p1','p2','p3','p4','p5','p6')) or
    (level='secondary' and grade in ('m1','m2','m3','m4','m5','m6')) or
    (level='university' and grade in ('u1','u2','u3','u4','u5','u6'))
  );
alter table public.questions drop constraint if exists questions_subject_topic_check;
alter table public.questions add constraint questions_subject_topic_check
  check (
    (subject='math' and topic in ('arithmetic','algebra','geometry','statistics','calculus','linear_algebra','other')) or
    (subject='science' and topic in ('biology','chemistry','physics','earth_space','other')) or
    (subject='english' and topic in ('vocabulary','grammar','reading','writing','other')) or
    (subject='thai' and topic in ('grammar_th','reading_th','literature','other')) or
    (subject='social' and topic in ('history','geography','civics','economics','other')) or
    (subject='iq' and topic in ('patterns','logic','spatial','other'))
  );

alter table public.questions drop constraint if exists questions_options_answer_check;
alter table public.questions add constraint questions_options_answer_check
  check (
    jsonb_typeof(opts)='array' and
    jsonb_array_length(opts)>=2 and
    answer>=0 and answer<jsonb_array_length(opts)
  );
alter table public.questions drop constraint if exists questions_official_source_check;
alter table public.questions add constraint questions_official_source_check
  check (source_type<>'official_verified' or source_url is not null);

create index if not exists questions_filter_idx
  on public.questions(level, subject, exam_track, grade, topic, difficulty);
create index if not exists questions_review_idx
  on public.questions(review_status, subject, topic);
create index if not exists questions_source_idx
  on public.questions(source_type, source_year);

-- Question pool is restricted to approved items. The API should apply the same condition.
create or replace view public.approved_question_bank
with (security_invoker = true) as
select id, level, subject, difficulty, q, opts, answer, why,
       exam_track, grade, grade_assignment, topic, exam_source,
       source_type, source_url, source_year, source_note, review_status
from public.questions
where review_status='approved';

comment on table public.questions is
  'Question bank. subject/topic must match. Official questions require verifiable source_url and review_status=approved.';
comment on column public.questions.source_type is
  'official_verified only for verified public exam source; adapted_with_source for attributed adaptation; generated_practice for original practice.';
comment on column public.questions.answer is
  'Zero-based index into opts; must be independently checked before review_status=approved.';

commit;

-- Game and mock-exam tables required by the current Edge Function.
alter table public.game_rounds
  add column if not exists exam_track text not null default 'general';

alter table public.game_rounds drop constraint if exists game_rounds_exam_track_check;
alter table public.game_rounds add constraint game_rounds_exam_track_check
  check (exam_track in ('general','highschool','posn','university'));

create table if not exists public.mock_exam_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  exam_track text not null check (exam_track in ('general','highschool','posn','university')),
  level text not null check (level in ('primary','secondary','university')),
  subject text not null check (subject in ('all','math','science','english','thai','social','iq')),
  question_ids text[] not null default '{}',
  question_snapshot jsonb not null,
  question_count integer not null check (question_count > 0),
  duration_seconds integer not null check (duration_seconds > 0),
  pass_percent integer not null check (pass_percent between 50 and 80),
  started_at timestamptz not null default now(),
  ends_at timestamptz not null,
  answers jsonb not null default '[]'::jsonb,
  submitted_at timestamptz,
  correct_count integer not null default 0 check (correct_count >= 0),
  score_percent numeric(5,2),
  passed boolean not null default false,
  certificate_code text unique,
  created_at timestamptz not null default now()
);
create index if not exists mock_exam_attempts_user_created_idx
  on public.mock_exam_attempts(user_id, created_at desc);
create index if not exists mock_exam_attempts_certificate_idx
  on public.mock_exam_attempts(certificate_code) where certificate_code is not null;
alter table public.mock_exam_attempts enable row level security;
-- No client policies: the Edge Function accesses attempts through service_role.

-- Audit: inspect this result after running. Legacy records intentionally remain needs_review.
select subject, topic, exam_track, level, review_status, source_type, count(*) as question_count
from public.questions
group by subject, topic, exam_track, level, review_status, source_type
order by subject, topic, level, exam_track;


-- Solomon Exam Bank sample set (migration 015)
-- These are newly written practice questions, not copied official exam questions.
-- Answer index is zero-based. Each item is mapped to one subject/topic and has a short rationale.
begin;
insert into public.questions
(id,level,subject,difficulty,q,opts,answer,why,exam_track,grade,grade_assignment,topic,exam_source,source_type,source_url,source_year,source_note,review_status)
values
('sol-math-arith-001','primary','math','easy','เศษส่วน 3/4 เท่ากับทศนิยมข้อใด?','["0.25","0.5","0.75","1.25"]'::jsonb,2,'3 ÷ 4 = 0.75 จึงตรงกับตัวเลือกที่สาม','general','p5','explicit','arithmetic','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-math-alg-001','secondary','math','medium','ถ้า 5x + 4 = 29 แล้ว x มีค่าเท่าใด?','["3","4","5","6"]'::jsonb,2,'ลบ 4 ได้ 5x=25 แล้วหาร 5 จึงได้ x=5','general','m2','explicit','algebra','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-math-geo-001','secondary','math','medium','วงกลมมีรัศมี 7 หน่วย พื้นที่เท่าใด เมื่อใช้ π=22/7?','["44","88","154","308"]'::jsonb,2,'พื้นที่วงกลม = πr² = 22/7 × 7 × 7 = 154','general','m3','explicit','geometry','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-math-stat-001','secondary','math','medium','ข้อมูล 2, 4, 4, 6, 9 มีมัธยฐานเท่าใด?','["2","4","5","6"]'::jsonb,1,'เรียงข้อมูลแล้ว ค่าตรงกลางลำดับที่สามคือ 4','general','m2','explicit','statistics','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-math-calc-001','university','math','hard','อนุพันธ์ของ f(x)=3x²−5x+2 คือข้อใด?','["6x−5","3x−5","6x+2","x²−5"]'::jsonb,0,'ใช้กฎกำลัง: d(3x²)/dx=6x และ d(−5x)/dx=−5','general','u1','explicit','calculus','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-sci-bio-001','primary','science','easy','อวัยวะใดทำหน้าที่สูบฉีดเลือดไปทั่วร่างกาย?','["ปอด","หัวใจ","ตับ","ไต"]'::jsonb,1,'หัวใจบีบตัวเพื่อส่งเลือดไปยังปอดและส่วนต่าง ๆ ของร่างกาย','general','p5','explicit','biology','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-sci-chem-001','secondary','science','medium','สูตรเคมี H₂O ประกอบด้วยธาตุใดบ้าง?','["ไฮโดรเจนและออกซิเจน","ไฮโดรเจนและคาร์บอน","ออกซิเจนและไนโตรเจน","คาร์บอนและออกซิเจน"]'::jsonb,0,'โมเลกุลน้ำมีไฮโดรเจน 2 อะตอมและออกซิเจน 1 อะตอม','general','m1','explicit','chemistry','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-sci-phys-001','secondary','science','medium','หน่วย SI ของแรงคือหน่วยใด?','["จูล","วัตต์","นิวตัน","ปาสกาล"]'::jsonb,2,'แรงมีหน่วย SI เป็นนิวตัน (N)','general','m2','explicit','physics','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-sci-earth-001','primary','science','easy','โลกหมุนรอบตัวเองครบหนึ่งรอบทำให้เกิดปรากฏการณ์ใดเป็นหลัก?','["ฤดูกาล","กลางวันและกลางคืน","ข้างขึ้นข้างแรม","สุริยุปราคา"]'::jsonb,1,'การหมุนรอบแกนโลกทำให้พื้นที่ต่าง ๆ หันเข้าหาและออกจากดวงอาทิตย์','general','p4','explicit','earth_space','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-eng-vocab-001','primary','english','easy','Choose the closest meaning of “rapid”.','["slow","quick","quiet","weak"]'::jsonb,1,'Rapid means happening at a fast speed; quick is the closest synonym.','general','p6','explicit','vocabulary','Solomon original practice','generated_practice',null,null,'เขียนใหม่เพื่อฝึกคำศัพท์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-eng-grammar-001','secondary','english','medium','Choose the grammatically correct sentence.','["They has finished.","They have finished.","They is finished.","They having finished."]'::jsonb,1,'They เป็นประธานพหูพจน์ จึงใช้ have ใน Present Perfect','general','m3','explicit','grammar','Solomon original practice','generated_practice',null,null,'เขียนใหม่เพื่อฝึกไวยากรณ์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-eng-reading-001','secondary','english','medium','Read: “Mina missed the bus, so she walked to school.” Why did Mina walk to school?','["She missed the bus.","She wanted exercise.","The school was closed.","It was raining."]'::jsonb,0,'ประโยคระบุเหตุผลโดยตรงว่าเธอพลาดรถโดยสาร','general','m2','explicit','reading','Solomon original practice','generated_practice',null,null,'เขียนใหม่เพื่อฝึกอ่าน ไม่ใช่ข้อสอบทางการ','approved'),
('sol-eng-writing-001','secondary','english','medium','Which sentence is the clearest formal request?','["Give me that now.","I want it.","Could you please send the report by Friday?","Send it, okay?"]'::jsonb,2,'เป็นประโยคสุภาพ ระบุการกระทำและกำหนดเวลาอย่างชัดเจน','general','m4','explicit','writing','Solomon original practice','generated_practice',null,null,'เขียนใหม่เพื่อฝึกเขียน ไม่ใช่ข้อสอบทางการ','approved'),
('sol-thai-grammar-001','primary','thai','easy','คำใดเป็นคำกริยาในประโยค “น้องอ่านหนังสือทุกวัน”?','["น้อง","อ่าน","หนังสือ","ทุกวัน"]'::jsonb,1,'อ่าน เป็นคำแสดงการกระทำของประธาน','general','p4','explicit','grammar_th','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกภาษาไทย ไม่ใช่ข้อสอบทางการ','approved'),
('sol-thai-reading-001','secondary','thai','medium','อ่านข้อความ “การปลูกต้นไม้ช่วยเพิ่มพื้นที่สีเขียวและลดความร้อนในชุมชน” ใจความสำคัญคือข้อใด?','["ต้นไม้ต้องรดน้ำทุกวัน","ต้นไม้ช่วยให้ชุมชนร่มรื่นและเย็นลง","ชุมชนมีถนนหลายสาย","การปลูกต้นไม้ทำได้เฉพาะในสวน"]'::jsonb,1,'ข้อความเน้นประโยชน์ของต้นไม้ต่อพื้นที่สีเขียวและอุณหภูมิชุมชน','general','m1','explicit','reading_th','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกอ่านจับใจความ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-thai-lit-001','secondary','thai','medium','การพิจารณาคุณค่าด้านวรรณศิลป์ของวรรณคดีควรพิจารณาสิ่งใด?','["จำนวนหน้าของหนังสือ","การใช้ภาษา ภาพพจน์ และเสียง","ราคาหนังสือ","ขนาดตัวอักษร"]'::jsonb,1,'คุณค่าด้านวรรณศิลป์เกี่ยวข้องกับกลวิธีการใช้ภาษาและความงามของถ้อยคำ','general','m4','explicit','literature','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกวรรณคดี ไม่ใช่ข้อสอบทางการ','approved'),
('sol-social-history-001','secondary','social','medium','หลักฐานประเภทใดเป็นหลักฐานชั้นต้นสำหรับศึกษาประวัติศาสตร์ร่วมสมัย?','["บทความสรุปที่เขียนภายหลัง","บันทึกหรือจดหมายที่ผู้ร่วมเหตุการณ์เขียนในช่วงเวลานั้น","หนังสือเรียนฉบับใหม่","สารคดีที่เรียบเรียงจากหลายแหล่ง"]'::jsonb,1,'เอกสารที่สร้างขึ้นในช่วงเหตุการณ์โดยผู้เกี่ยวข้องเป็นหลักฐานชั้นต้น','general','m3','explicit','history','โจทย์ฝึก Solomon','generated_practice',null,null,'เขียนใหม่เพื่อฝึกประวัติศาสตร์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-social-geo-001','primary','social','easy','แผนที่ใช้สัญลักษณ์และคำอธิบายสัญลักษณ์เพื่อประโยชน์ใด?','["บอกความหมายของสิ่งที่แสดงบนแผนที่","บอกอายุของผู้วาด","คำนวณเวลาเกิด","แสดงอุณหภูมิร่างกาย"]'::jsonb,0,'คำอธิบายสัญลักษณ์ช่วยให้ผู้อ่านแปลความหมายของข้อมูลบนแผนที่','general','p6','explicit','geography','โจทย์ฝึก Solomon','generated_practice',null,null,'เขียนใหม่เพื่อฝึกภูมิศาสตร์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-social-civic-001','secondary','social','medium','หลักการใดสอดคล้องกับการปกครองระบอบประชาธิปไตย?','["จำกัดสิทธิในการแสดงความคิดเห็น","เคารพเสียงข้างมากพร้อมคุ้มครองสิทธิของเสียงข้างน้อย","ให้บุคคลเดียวตัดสินใจทุกเรื่อง","ห้ามตรวจสอบการใช้อำนาจ"]'::jsonb,1,'ประชาธิปไตยยึดการมีส่วนร่วมและคุ้มครองสิทธิของทุกกลุ่ม','general','m3','explicit','civics','โจทย์ฝึก Solomon','generated_practice',null,null,'เขียนใหม่เพื่อฝึกหน้าที่พลเมือง ไม่ใช่ข้อสอบทางการ','approved'),
('sol-social-econ-001','secondary','social','medium','เมื่อราคาสินค้าสูงขึ้น โดยปัจจัยอื่นคงที่ ปริมาณความต้องการซื้อโดยทั่วไปเปลี่ยนอย่างไร?','["เพิ่มขึ้น","ลดลง","คงเดิมเสมอ","กลายเป็นศูนย์ทุกกรณี"]'::jsonb,1,'ตามกฎอุปสงค์ เมื่อราคาสูงขึ้น ปริมาณเสนอซื้อโดยทั่วไปลดลงเมื่อปัจจัยอื่นคงที่','general','m2','explicit','economics','โจทย์ฝึก Solomon','generated_practice',null,null,'เขียนใหม่เพื่อฝึกเศรษฐศาสตร์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-iq-pattern-001','primary','iq','easy','ลำดับ 2, 4, 6, 8, ... จำนวนถัดไปคือเท่าใด?','["9","10","11","12"]'::jsonb,1,'ลำดับเพิ่มขึ้นครั้งละ 2','general','p4','explicit','patterns','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกเชาวน์ปัญญา ไม่ใช่ข้อสอบทางการ','approved'),
('sol-iq-logic-001','secondary','iq','medium','ทุกคนในชมรม A เป็นนักเรียน และมีสมาชิกชมรม A บางคนเป็นนักกีฬา ข้อสรุปใดถูกต้องแน่นอน?','["นักเรียนทุกคนเป็นนักกีฬา","สมาชิกชมรม A บางคนเป็นนักกีฬา","นักกีฬาทุกคนอยู่ชมรม A","ไม่มีสมาชิกชมรม A เป็นนักเรียน"]'::jsonb,1,'ข้อความกำหนดโดยตรงว่าสมาชิกชมรม A บางคนเป็นนักกีฬา','general','m2','explicit','logic','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกตรรกะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-iq-spatial-001','primary','iq','easy','ลูกบาศก์มีหน้าทั้งหมดกี่หน้า?','["4","5","6","8"]'::jsonb,2,'ลูกบาศก์มี 6 หน้าเป็นรูปสี่เหลี่ยมจัตุรัส','general','p5','explicit','spatial','โจทย์ฝึก Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกมิติสัมพันธ์ ไม่ใช่ข้อสอบทางการ','approved')
on conflict (id) do update set
 level=excluded.level,subject=excluded.subject,difficulty=excluded.difficulty,q=excluded.q,
 opts=excluded.opts,answer=excluded.answer,why=excluded.why,exam_track=excluded.exam_track,
 grade=excluded.grade,grade_assignment=excluded.grade_assignment,topic=excluded.topic,
 exam_source=excluded.exam_source,source_type=excluded.source_type,source_url=excluded.source_url,
 source_year=excluded.source_year,source_note=excluded.source_note,review_status=excluded.review_status,
 updated_at=now();
commit;

-- Verify answer indexes and subject/topic grouping.
select subject,topic,level,difficulty,count(*) as total,
       count(*) filter (where review_status='approved') as approved
from public.questions
group by subject,topic,level,difficulty
order by subject,topic,level,difficulty;
