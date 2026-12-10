-- Question bank provenance, review status, and safer topic taxonomy.
-- Existing rows are generated practice material unless a verifiable source is added.
alter table public.questions
  add column if not exists source_type text not null default 'generated_practice',
  add column if not exists source_url text,
  add column if not exists source_year integer,
  add column if not exists source_note text,
  add column if not exists review_status text not null default 'needs_review',
  add column if not exists answer_reviewed_at timestamptz,
  add column if not exists grade_assignment text not null default 'difficulty_estimate';

update public.questions set grade_assignment='difficulty_estimate' where grade is not null and (grade_assignment is null or grade_assignment='');

update public.questions
set source_type='generated_practice',
    source_url=null,
    source_year=null,
    source_note=coalesce(nullif(source_note,''),'โจทย์ฝึกที่จัดทำใหม่เพื่อฝึกตามแนวเนื้อหา ไม่ใช่ข้อสอบทางการที่ยืนยันแหล่งที่มา'),
    review_status=coalesce(nullif(review_status,''),'needs_review')
where source_type is null or source_type='';

alter table public.questions drop constraint if exists questions_source_type_check;
alter table public.questions add constraint questions_source_type_check
  check (source_type in ('official_verified','adapted_with_source','generated_practice'));
alter table public.questions drop constraint if exists questions_review_status_check;
alter table public.questions add constraint questions_review_status_check
  check (review_status in ('needs_review','content_reviewed','answer_reviewed','verified_source'));
alter table public.questions drop constraint if exists questions_source_year_check;
alter table public.questions add constraint questions_source_year_check
  check (source_year is null or source_year between 1900 and 2100);
alter table public.questions drop constraint if exists questions_official_source_check;
alter table public.questions add constraint questions_official_source_check
  check (source_type <> 'official_verified' or (source_url is not null and source_year is not null));

alter table public.questions drop constraint if exists questions_grade_assignment_check;
alter table public.questions add constraint questions_grade_assignment_check check (grade_assignment in ('curriculum_verified','difficulty_estimate','teacher_assigned'));

create index if not exists questions_provenance_idx on public.questions(source_type, review_status, source_year);

update public.questions set topic = case
  when subject='math' and q ilike any(array['%เมทริกซ์%','%เวกเตอร์%','%linear algebra%','%ผลคูณจุด%']) then 'linear_algebra'
  when subject='math' and q ilike any(array['%อนุพันธ์%','%อินทิกรัล%','%ลิมิต%','%calculus%']) then 'calculus'
  when subject='math' and q ilike any(array['%ความน่าจะเป็น%','%ค่าเฉลี่ย%','%มัธยฐาน%','%ส่วนเบี่ยงเบน%','%สถิติ%']) then 'statistics'
  when subject='math' and q ilike any(array['%สามเหลี่ยม%','%สี่เหลี่ยม%','%วงกลม%','%พื้นที่%','%มุม%','%ปริมาตร%','%เส้นรอบรูป%']) then 'geometry'
  when subject='math' and q ilike any(array['%สมการ%','%พหุนาม%','%ฟังก์ชัน%','%อัตราส่วน%','%ร้อยละ%','%log_%','% sin %','% cos %']) then 'algebra'
  when subject='math' then 'arithmetic'
  when subject='science' and q ilike any(array['%เซลล์%','%พืช%','%สัตว์%','%สิ่งมีชีวิต%','%ชีว%','%DNA%','%เอนไซม์%','%ระบบนิเวศ%']) then 'biology'
  when subject='science' and q ilike any(array['%กรด%','%เบส%','%สารละลาย%','%ธาตุ%','%ปฏิกิริยา%','%พันธะ%','%โมลาร์%','%สูตรเคมี%']) then 'chemistry'
  when subject='science' and q ilike any(array['%แรง%','%นิวตัน%','%พลังงาน%','%ความเร่ง%','%การเคลื่อนที่%','%คลื่น%','%ไฟฟ้า%','%ความต้านทาน%']) then 'physics'
  when subject='science' then 'earth_space'
  when subject='english' and q ilike any(array['%sentence%','%tense%','%voice%','%grammar%','%reported speech%','%connector%','%relative pronoun%']) then 'grammar'
  when subject='english' and q ilike any(array['%meaning%','%opposite%','%word%','%plural%','%idiom%']) then 'vocabulary'
  when subject='english' then 'reading'
  when subject='thai' and q ilike any(array['%อ่าน%','%ใจความ%','%สรุปความ%','%บรรณานุกรม%']) then 'reading_th'
  when subject='thai' and q ilike any(array['%วรรณคดี%','%วรรณกรรม%','%ภาพพจน์%','%อุปมา%','%อุปลักษณ์%']) then 'literature'
  when subject='thai' then 'grammar_th'
  when subject='social' and q ilike any(array['%ประวัติ%','%อาเซียน%','%ก่อตั้ง%','%รัฐธรรมนูญ%']) then 'history'
  when subject='social' and q ilike any(array['%ภูมิประเทศ%','%ทิศ%','%ภูมิศาสตร์%','%แผนที่%','%ทวีป%','%แม่น้ำ%']) then 'geography'
  when subject='social' and q ilike any(array['%อุปสงค์%','%เศรษฐ%','%gdp%','%เงินเฟ้อ%','%ภาษี%','%ต้นทุนค่าเสียโอกาส%']) then 'economics'
  when subject='social' then 'civics'
  when subject='iq' and q ilike any(array['%รูปแบบ%','%อนุกรม%','%ลำดับ%']) then 'patterns'
  when subject='iq' then 'logic'
  else 'general' end
where topic is null or topic='general';

create index if not exists questions_filter_idx on public.questions(level, grade, subject, topic, difficulty, exam_track);
