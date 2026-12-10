-- Question bank audit and filter alignment.
-- Fix confirmed answer-key errors found by comparing stored answers with explanations.
update public.questions set answer=0 where id in (
'mock-general-math-001','mock-highschool-math-001','mock-posn-math-001','mock-university-math-001',
'mock-general-math-015','mock-highschool-math-015','mock-posn-math-015','mock-university-math-015'
);

-- Classify conservatively; uncertain items remain available under "other".
update public.questions set topic=case
when subject='math' and q ilike any(array['%อนุพันธ์%','%อินทิกรัล%','%ลิมิต%']) then 'calculus'
when subject='math' and q ilike any(array['%เมทริกซ์%','%เวกเตอร์%']) then 'linear_algebra'
when subject='math' and q ilike any(array['%ความน่าจะเป็น%','%ค่าเฉลี่ย%','%มัธยฐาน%','%สถิติ%','%ลูกเต๋า%']) then 'statistics'
when subject='math' and q ilike any(array['%สามเหลี่ยม%','%สี่เหลี่ยม%','%วงกลม%','%พื้นที่%','%มุม%','%ปริมาตร%','%พีทาโกรัส%']) then 'geometry'
when subject='math' and q ilike any(array['%สมการ%','%พหุนาม%','%ฟังก์ชัน%','%อัตราส่วน%','%ร้อยละ%','%log_%','% sin %','% cos %']) then 'algebra'
when subject='math' and q ilike any(array['%จำนวนเฉพาะ%','%คำนวณ%','%เศษส่วน%','%รากที่สอง%','%หาร%','%บวก%','%ลบ%','%คูณ%']) then 'arithmetic'
when subject='science' and q ilike any(array['%เซลล์%','%พืช%','%สัตว์%','%ชีว%','%DNA%','%เอนไซม์%','%ระบบนิเวศ%','%สังเคราะห์ด้วยแสง%','%ผู้ผลิต%']) then 'biology'
when subject='science' and q ilike any(array['%กรด%','%เบส%','%สารละลาย%','%ธาตุ%','%ปฏิกิริยา%','%พันธะ%','%สูตรเคมี%','%H₂O%']) then 'chemistry'
when subject='science' and q ilike any(array['%แรง%','%นิวตัน%','%พลังงาน%','%ความเร่ง%','%การเคลื่อนที่%','%คลื่น%','%ไฟฟ้า%','%ความต้านทาน%','%โอห์ม%','%กระแส%','%แม่เหล็ก%','%เสียง%']) then 'physics'
when subject='science' and q ilike any(array['%ดาว%','%โลก%','%ดวงอาทิตย์%','%ดวงจันทร์%','%จักรวาล%','%อวกาศ%','%บรรยากาศ%']) then 'earth_space'
when subject='english' and q ilike any(array['%sentence%','%tense%','%verb%','%grammar%','%article%','%preposition%','%passive%','%plural%','%conditional%']) then 'grammar'
when subject='english' and q ilike any(array['%meaning%','%opposite%','%word%','%idiom%']) then 'vocabulary'
when subject='english' and q ilike any(array['%read%','%passage%','%paragraph%']) then 'reading'
when subject='thai' and q ilike any(array['%อ่าน%','%ใจความ%','%สรุปความ%','%จับใจความ%']) then 'reading_th'
when subject='thai' and q ilike any(array['%วรรณคดี%','%วรรณกรรม%','%ภาพพจน์%','%อุปมา%','%อุปลักษณ์%','%กลอน%']) then 'literature'
when subject='thai' and q ilike any(array['%คำควบกล้ำ%','%คำพ้อง%','%คำซ้อน%','%ประโยค%','%ราชาศัพท์%','%อักษรนำ%','%สำนวน%']) then 'grammar_th'
when subject='social' and q ilike any(array['%ประวัติศาสตร์%','%สุโขทัย%','%อยุธยา%','%รัตนโกสินทร์%','%สงคราม%']) then 'history'
when subject='social' and q ilike any(array['%ภูมิประเทศ%','%ภูมิศาสตร์%','%แผนที่%','%ทวีป%','%แม่น้ำ%','%เส้นศูนย์สูตร%','%ภูมิอากาศ%']) then 'geography'
when subject='social' and q ilike any(array['%อุปสงค์%','%อุปทาน%','%เศรษฐ%','%gdp%','%เงินเฟ้อ%','%ต้นทุนค่าเสียโอกาส%']) then 'economics'
when subject='social' and q ilike any(array['%รัฐธรรมนูญ%','%หน้าที่พลเมือง%','%สิทธิ%','%รัฐบาล%','%ประชาธิปไตย%','%อาเซียน%']) then 'civics'
when subject='iq' and q ilike any(array['%รูปแบบ%','%อนุกรม%','%ลำดับ%','%sequence%']) then 'patterns'
when subject='iq' and q ilike any(array['%ตรรก%','%เหตุผล%','%เงื่อนไข%','%logic%']) then 'logic'
when subject='iq' and q ilike any(array['%ภาพ%','%ลูกบาศก์%','%มิติ%','%หมุน%','%พับ%']) then 'spatial'
else 'other' end;

-- Existing grade values were missing. Fill only as an estimate based on level/difficulty;
-- the UI explicitly labels these as recommended grades, not curriculum-verified grades.
update public.questions set grade=case
when level='primary' and difficulty='easy' then 'p4'
when level='primary' and difficulty='medium' then 'p5'
when level='primary' and difficulty='hard' then 'p6'
when level='secondary' and difficulty='easy' then 'm1'
when level='secondary' and difficulty='medium' then 'm3'
when level='secondary' and difficulty='hard' then 'm5'
when level='university' and difficulty='easy' then 'u1'
when level='university' and difficulty='medium' then 'u2'
when level='university' and difficulty='hard' then 'u3'
else grade end, grade_assignment='difficulty_estimate'
where grade is null or grade_assignment='difficulty_estimate';

-- These are generated practice questions. URLs below point to public exam archives/frameworks,
-- not to a claim that an individual generated question is an official exam item.
update public.questions set
source_type='generated_practice',
source_url=case when exam_track in ('general','highschool') then 'https://www.niets.or.th/th/catalog/view/630'
when exam_track='posn' then 'https://www.posn.or.th/examination/'
when exam_track='university' then 'https://www.mytcas.com/answers/' else null end,
source_year=case when exam_track in ('general','highschool') then 2568 when exam_track='university' then 2569 else null end,
source_note=case when exam_track in ('general','highschool') then 'โจทย์ฝึกจัดทำใหม่ ใช้คลังข้อสอบและกรอบเนื้อหา O-NET ของ สทศ. เป็นแหล่งเทียบเคียง ไม่ใช่ข้อสอบจริง'
when exam_track='posn' then 'โจทย์ฝึกจัดทำใหม่ ใช้คลังข้อสอบและขอบเขตเนื้อหาของมูลนิธิ สอวน. เป็นแหล่งเทียบเคียง ไม่ใช่ข้อสอบจริง'
when exam_track='university' then 'โจทย์ฝึกจัดทำใหม่ ใช้ข้อสอบพร้อมเฉลย A-Level ของ myTCAS เป็นแหล่งเทียบเคียง ไม่ใช่ข้อสอบจริง'
else coalesce(source_note,'โจทย์ฝึกจัดทำใหม่') end
where source_type='generated_practice' or source_type is null;
