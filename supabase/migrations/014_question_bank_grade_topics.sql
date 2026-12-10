-- Granular question-bank filters: grade/year and curriculum topic.
alter table public.questions add column if not exists grade text;
alter table public.questions add column if not exists topic text;

-- Initial placement for the existing practice bank. These are broad study bands;
-- teachers/admins can refine each question's grade and topic later.
update public.questions
set grade = case
  when level='primary' then case difficulty when 'easy' then 'p1' when 'medium' then 'p3' else 'p5' end
  when level='secondary' then case difficulty when 'easy' then 'm1' when 'medium' then 'm3' else 'm5' end
  when level='university' then case difficulty when 'easy' then 'u1' when 'medium' then 'u2' else 'u3' end
  else null end
where grade is null;

update public.questions
set topic = case
  when subject='math' and (q ilike any(array['%เมทริกซ์%','%เวกเตอร์%','%linear%'])) then 'linear_algebra'
  when subject='math' and (q ilike any(array['%อนุพันธ์%','%อินทิกรัล%','%ลิมิต%','%calculus%'])) then 'calculus'
  when subject='math' and (q ilike any(array['%สามเหลี่ยม%','%สี่เหลี่ยม%','%วงกลม%','%พื้นที่%','%มุม%'])) then 'geometry'
  when subject='math' and (q ilike any(array['%ความน่าจะเป็น%','%ค่าเฉลี่ย%','%สถิติ%'])) then 'statistics'
  when subject='math' and (q ilike any(array['%สมการ%','%พหุนาม%','%ฟังก์ชัน%','%x%'])) then 'algebra'
  when subject='math' then 'arithmetic'
  when subject='science' and (q ilike any(array['%เซลล์%','%พืช%','%สัตว์%','%สิ่งมีชีวิต%','%ชีว%'])) then 'biology'
  when subject='science' and (q ilike any(array['%กรด%','%เบส%','%สารละลาย%','%ธาตุ%','%ปฏิกิริยา%'])) then 'chemistry'
  when subject='science' and (q ilike any(array['%แรง%','%นิวตัน%','%พลังงาน%','%ความเร่ง%','%การเคลื่อนที่%'])) then 'physics'
  when subject='science' then 'earth_space'
  when subject='english' and (q ilike any(array['%sentence%','%tense%','%voice%','%grammar%','%reported speech%','%connector%'])) then 'grammar'
  when subject='english' and (q ilike any(array['%meaning%','%opposite%','%word%','%plural%'])) then 'vocabulary'
  when subject='english' then 'reading'
  when subject='thai' and (q ilike any(array['%อ่าน%','%ใจความ%'])) then 'reading_th'
  when subject='thai' and (q ilike any(array['%วรรณคดี%','%วรรณกรรม%'])) then 'literature'
  when subject='thai' then 'grammar_th'
  when subject='social' and (q ilike any(array['%ประวัติ%','%อาเซียน%','%ก่อตั้ง%'])) then 'history'
  when subject='social' and (q ilike any(array['%ภูมิประเทศ%','%ทิศ%','%ภูมิศาสตร์%'])) then 'geography'
  when subject='social' and (q ilike any(array['%อุปสงค์%','%เศรษฐ%','%gdp%'])) then 'economics'
  when subject='social' then 'civics'
  when subject='iq' and (q ilike any(array['%รูปแบบ%','%อนุกรม%'])) then 'patterns'
  when subject='iq' then 'logic'
  else 'general'
end
where topic is null;

create index if not exists questions_filter_idx
on public.questions(level, grade, subject, topic, difficulty, exam_track);
