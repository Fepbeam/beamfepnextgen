-- Solomon question bank upgrade: migrations 016–022.
-- Use ONLY if your database is currently at migration 015.
-- Run once in Supabase SQL Editor. Do not rerun if migrations 016–022 were already applied.
-- Original practice questions are not official past-paper questions.


-- ===== supabase/migrations/016_question_bank_audit_and_filter_alignment.sql =====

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
source_year=case when exam_track in ('general','highschool') then 2025 when exam_track='university' then 2026 else null end,
source_note=case when exam_track in ('general','highschool') then 'โจทย์ฝึกจัดทำใหม่ ใช้คลังข้อสอบและกรอบเนื้อหา O-NET ของ สทศ. เป็นแหล่งเทียบเคียง ไม่ใช่ข้อสอบจริง'
when exam_track='posn' then 'โจทย์ฝึกจัดทำใหม่ ใช้คลังข้อสอบและขอบเขตเนื้อหาของมูลนิธิ สอวน. เป็นแหล่งเทียบเคียง ไม่ใช่ข้อสอบจริง'
when exam_track='university' then 'โจทย์ฝึกจัดทำใหม่ ใช้ข้อสอบพร้อมเฉลย A-Level ของ myTCAS เป็นแหล่งเทียบเคียง ไม่ใช่ข้อสอบจริง'
else coalesce(source_note,'โจทย์ฝึกจัดทำใหม่') end
where source_type='generated_practice' or source_type is null;


-- ===== supabase/migrations/017_add_curated_practice_questions.sql =====

-- 36 newly authored, structured practice questions for the general practice track.
-- Each item has an explicit subject/topic, an approximate grade, an explanation and a public framework reference.
-- These are not copied official questions; answer review status remains needs_review.
insert into public.questions
(id,level,subject,difficulty,q,opts,answer,why,exam_track,exam_source,topic,grade,grade_assignment,source_type,source_url,source_year,source_note,review_status)
values
('practice-017-math-001','primary','math','easy','3/4 + 1/8 มีค่าเท่าใด?','["5/8","7/8","1","9/8"]'::jsonb,1,'3/4 = 6/8 แล้ว 6/8 + 1/8 = 7/8','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','arithmetic','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อคณิตศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-math-002','primary','math','easy','รูปสี่เหลี่ยมผืนผ้ากว้าง 7 ซม. ยาว 12 ซม. มีพื้นที่เท่าใด?','["19 ตร.ซม.","38 ตร.ซม.","84 ตร.ซม.","96 ตร.ซม."]'::jsonb,2,'พื้นที่ = กว้าง × ยาว = 7 × 12 = 84 ตารางเซนติเมตร','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','geometry','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อคณิตศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-math-003','primary','math','medium','ค่าเฉลี่ยของ 4, 6, 8 และ 10 เท่ากับเท่าใด?','["6","7","8","9"]'::jsonb,1,'ผลรวม 28 หารด้วย 4 ได้ 7','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','statistics','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อคณิตศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-math-004','primary','math','medium','อัตราส่วนนักเรียนชายต่อนักเรียนหญิงเป็น 2:3 ถ้ามีนักเรียนทั้งหมด 25 คน จะมีนักเรียนหญิงกี่คน?','["10 คน","12 คน","15 คน","18 คน"]'::jsonb,2,'รวม 5 ส่วน แต่ละส่วนมี 5 คน นักเรียนหญิงมี 3×5 = 15 คน','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','algebra','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อคณิตศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-math-005','primary','math','medium','ถ้า 5x − 4 = 21 แล้ว x มีค่าเท่าใด?','["3","4","5","6"]'::jsonb,2,'บวก 4 ทั้งสองข้างได้ 5x = 25 ดังนั้น x = 5','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','algebra','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อคณิตศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-math-006','primary','math','easy','จำนวนใดเป็นจำนวนเฉพาะ?','["21","27","29","33"]'::jsonb,2,'29 มีตัวหารบวกเพียง 1 และ 29 ส่วนตัวเลือกอื่นหารด้วย 3 ลงตัว','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','arithmetic','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อคณิตศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-science-001','primary','science','easy','พืชใช้แก๊สใดร่วมกับน้ำในการสังเคราะห์ด้วยแสง?','["ออกซิเจน","คาร์บอนไดออกไซด์","ไนโตรเจน","ฮีเลียม"]'::jsonb,1,'พืชใช้คาร์บอนไดออกไซด์และน้ำ โดยอาศัยพลังงานแสงในการสังเคราะห์ด้วยแสง','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','biology','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อวิทยาศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-science-002','primary','science','easy','สิ่งมีชีวิตใดทำหน้าที่เป็นผู้ผลิตในห่วงโซ่อาหาร?','["เห็ด","หญ้า","กระต่าย","เหยี่ยว"]'::jsonb,1,'หญ้าสร้างอาหารเองได้ด้วยการสังเคราะห์ด้วยแสง จึงเป็นผู้ผลิต','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','biology','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อวิทยาศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-science-003','primary','science','medium','น้ำเปลี่ยนจากของเหลวเป็นแก๊สที่ผิวหน้าได้ด้วยกระบวนการใด?','["การแข็งตัว","การควบแน่น","การระเหย","การหลอมเหลว"]'::jsonb,2,'การระเหยคือการเปลี่ยนสถานะจากของเหลวเป็นแก๊สที่ผิวหน้าของของเหลว','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','chemistry','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อวิทยาศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-science-004','primary','science','medium','เมื่อขั้วเหนือของแม่เหล็กแท่งเข้าใกล้ขั้วเหนือของแม่เหล็กอีกแท่ง จะเกิดอะไรขึ้น?','["ดูดกัน","ผลักกัน","ไม่เกิดแรง","หลอมรวมกัน"]'::jsonb,1,'ขั้วแม่เหล็กชนิดเดียวกันผลักกัน ส่วนขั้วต่างชนิดกันดูดกัน','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','physics','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อวิทยาศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-science-005','primary','science','easy','เสียงไม่สามารถเดินทางผ่านบริเวณใดได้?','["อากาศ","น้ำ","เหล็ก","สุญญากาศ"]'::jsonb,3,'เสียงต้องอาศัยตัวกลางในการส่งผ่าน จึงเดินทางผ่านสุญญากาศไม่ได้','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','physics','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อวิทยาศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-science-006','primary','science','easy','การหมุนรอบตัวเองของโลกทำให้เกิดปรากฏการณ์ใด?','["ฤดูกาล","กลางวันและกลางคืน","ข้างขึ้นข้างแรม","สุริยุปราคา"]'::jsonb,1,'โลกหมุนรอบแกนของตนเอง ทำให้บริเวณต่าง ๆ หันเข้าหาดวงอาทิตย์สลับกับหันออก','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','earth_space','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อวิทยาศาสตร์ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-english-001','primary','english','easy','Choose the correct form: “She ___ a book now.”','["read","reads","is reading","reading"]'::jsonb,2,'“Now” signals the present continuous: is + verb-ing','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาอังกฤษ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-english-002','primary','english','easy','Choose the correct past form: “Yesterday, we ___ to the park.”','["go","goes","went","going"]'::jsonb,2,'“Yesterday” indicates the past; the past form of go is went','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาอังกฤษ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-english-003','primary','english','medium','Choose the correct preposition: “I am interested ___ science.”','["at","in","on","for"]'::jsonb,1,'The adjective “interested” is followed by the preposition “in”','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาอังกฤษ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-english-004','primary','english','easy','What is the plural form of “mouse”?','["mouses","mice","mices","mouse"]'::jsonb,1,'The irregular plural of mouse is mice','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','vocabulary','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาอังกฤษ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-english-005','primary','english','medium','Which word is closest in meaning to “enormous”?','["tiny","huge","narrow","quiet"]'::jsonb,1,'Enormous means very large; “huge” is the closest meaning','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','vocabulary','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาอังกฤษ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-english-006','primary','english','medium','Choose the correct article: “He is ___ honest man.”','["a","an","the","no article"]'::jsonb,1,'The h in “honest” is silent, so the word begins with a vowel sound and takes “an”','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาอังกฤษ O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-thai-001','primary','thai','easy','คำใดเป็นคำพ้องเสียง?','["การ – กาล","บ้าน – เรือน","สูง – ต่ำ","ดี – ชั่ว"]'::jsonb,0,'การ และ กาล ออกเสียงเหมือนกันแต่เขียนและมีความหมายต่างกัน','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar_th','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาไทย O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-thai-002','primary','thai','medium','ข้อใดเป็นประโยคความรวม?','["ฝนตกหนัก","น้องอ่านหนังสือและพี่ทำการบ้าน","เด็กที่ยิ้มเป็นนักเรียน","เขานอนหลับ"]'::jsonb,1,'มีใจความหลักสองส่วนเชื่อมกันด้วยคำว่า “และ”','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar_th','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาไทย O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-thai-003','primary','thai','easy','สำนวน “จับปลาสองมือ” หมายถึงข้อใด?','["ทำงานอย่างรอบคอบ","ทำสองอย่างพร้อมกันจนเสี่ยงไม่สำเร็จ","ช่วยเหลือผู้อื่น","อดทนรอเวลา"]'::jsonb,1,'หมายถึงมุ่งทำหรือหวังเอาสองอย่างในเวลาเดียวกัน จนอาจพลาดทั้งคู่','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar_th','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาไทย O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-thai-004','primary','thai','medium','คำราชาศัพท์ “เสวย” มีความหมายตรงกับคำสามัญข้อใด?','["นอน","เดิน","กิน","พูด"]'::jsonb,2,'“เสวย” เป็นคำราชาศัพท์ที่ใช้ในความหมายว่า กิน','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar_th','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาไทย O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-thai-005','primary','thai','medium','ข้อใดเป็นคำอุปมา?','["เขาเป็นเสาหลักของบ้าน","เธอสวยเหมือนดอกไม้","เวลาเป็นเงินเป็นทอง","ใจหิน"]'::jsonb,1,'คำว่า “เหมือน” แสดงการเปรียบเทียบอย่างอุปมา','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','literature','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาไทย O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-thai-006','primary','thai','easy','ข้อใดใช้คำได้กระชับชัดเจนที่สุด?','["เขาทำการเดินไปโรงเรียน","เขาเดินไปโรงเรียน","เขาได้มีการเดินไปโรงเรียน","เขาทำการที่จะเดินไปโรงเรียน"]'::jsonb,1,'ประโยค “เขาเดินไปโรงเรียน” สื่อความตรงและไม่ใช้คำฟุ่มเฟือย','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','grammar_th','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อภาษาไทย O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-social-001','primary','social','easy','ประเทศไทยปกครองในระบอบใด?','["สมบูรณาญาสิทธิราชย์","ประชาธิปไตยอันมีพระมหากษัตริย์ทรงเป็นประมุข","สาธารณรัฐ","เผด็จการทหาร"]'::jsonb,1,'ประเทศไทยปกครองในระบอบประชาธิปไตยอันมีพระมหากษัตริย์ทรงเป็นประมุข','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','civics','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อสังคมศึกษา O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-social-002','primary','social','medium','เมื่อราคาสินค้าสูงขึ้น โดยปัจจัยอื่นคงที่ ปริมาณความต้องการซื้อโดยทั่วไปเป็นอย่างไร?','["เพิ่มขึ้น","ลดลง","คงเดิมเสมอ","กลายเป็นศูนย์ทันที"]'::jsonb,1,'ตามกฎอุปสงค์ เมื่อราคาสูงขึ้น ปริมาณความต้องการซื้อโดยทั่วไปลดลง เมื่อปัจจัยอื่นคงที่','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','economics','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อสังคมศึกษา O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-social-003','primary','social','easy','เส้นศูนย์สูตรแบ่งโลกออกเป็นซีกใด?','["ซีกตะวันออกและตะวันตก","ซีกเหนือและซีกใต้","ซีกแห้งและซีกชื้น","ซีกบกและซีกน้ำ"]'::jsonb,1,'เส้นศูนย์สูตรแบ่งโลกเป็นซีกโลกเหนือและซีกโลกใต้','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','geography','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อสังคมศึกษา O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-social-004','primary','social','medium','อาณาจักรสุโขทัยมีความสำคัญในประวัติศาสตร์ไทยด้านใดอย่างเด่นชัด?','["เป็นศูนย์กลางอาณานิคมยุโรป","เป็นหนึ่งในรัฐไทยยุคต้นที่มีหลักฐานทางประวัติศาสตร์สำคัญ","เป็นเมืองหลวงปัจจุบัน","เป็นที่ตั้งของกรุงศรีอยุธยา"]'::jsonb,1,'สุโขทัยเป็นรัฐสำคัญในประวัติศาสตร์ไทยยุคต้น และมีหลักฐานจารึกที่ใช้ศึกษาสังคมและการปกครอง','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','history','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อสังคมศึกษา O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-social-005','primary','social','easy','ภาษีที่รัฐจัดเก็บมีวัตถุประสงค์สำคัญข้อใด?','["ใช้เป็นรายได้สนับสนุนบริการสาธารณะ","ใช้เฉพาะซื้อสินค้าส่วนตัว","ทำให้ประชาชนไม่ต้องทำงาน","ยกเลิกกฎหมายทั้งหมด"]'::jsonb,0,'รายได้ภาษีใช้สนับสนุนบริการสาธารณะ เช่น การศึกษา สาธารณสุข และโครงสร้างพื้นฐาน','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','economics','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อสังคมศึกษา O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-social-006','primary','social','easy','อาเซียนก่อตั้งขึ้นเพื่อส่งเสริมสิ่งใดเป็นหลัก?','["การแข่งขันทางทหาร","ความร่วมมือระหว่างประเทศในภูมิภาค","การยกเลิกภาษาในภูมิภาค","การรวมทุกประเทศเป็นประเทศเดียว"]'::jsonb,1,'อาเซียนส่งเสริมความร่วมมือด้านเศรษฐกิจ สังคม วัฒนธรรม และความมั่นคงในภูมิภาค','general','โจทย์ฝึกใหม่ตามกรอบ O-NET','civics','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่โดยเทียบเคียงกรอบหัวข้อสังคมศึกษา O-NET ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-017-iq-001','primary','iq','easy','2, 4, 8, 16, ... จำนวนถัดไปคือเท่าใด?','["18","24","30","32"]'::jsonb,3,'แต่ละพจน์คูณ 2 ดังนั้น 16 × 2 = 32','general','โจทย์ฝึกเชาวน์ปัญญาจัดทำใหม่','patterns','p4','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่จากรูปแบบลำดับตัวเลข ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-017-iq-002','primary','iq','easy','1, 4, 9, 16, ... จำนวนถัดไปคือเท่าใด?','["20","24","25","36"]'::jsonb,2,'เป็นกำลังสองของ 1, 2, 3, 4 ดังนั้นพจน์ถัดไปคือ 5² = 25','general','โจทย์ฝึกเชาวน์ปัญญาจัดทำใหม่','patterns','p4','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่จากรูปแบบลำดับตัวเลข ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-017-iq-003','primary','iq','medium','ถ้าทุกดอกกุหลาบเป็นดอกไม้ และดอกไม้บางชนิดมีกลิ่นหอม ข้อสรุปใดถูกต้องแน่นอน?','["ดอกกุหลาบทุกดอกหอม","ดอกไม้ทุกชนิดเป็นกุหลาบ","กุหลาบเป็นดอกไม้","ดอกไม้ที่หอมทุกชนิดเป็นกุหลาบ"]'::jsonb,2,'เงื่อนไขแรกยืนยันว่ากุหลาบทุกดอกเป็นดอกไม้ แต่ข้อมูลเรื่องกลิ่นหอมไม่ยืนยันว่ากุหลาบหอม','general','โจทย์ฝึกเชาวน์ปัญญาจัดทำใหม่','logic','p5','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านการให้เหตุผล ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-017-iq-004','primary','iq','medium','มีลูกบาศก์เล็กเรียงเป็นแถวตรง 5 ก้อน เมื่อนับหน้าที่มองเห็นจากด้านบน จะเห็นกี่หน้า?','["1","2","4","5"]'::jsonb,3,'ลูกบาศก์แต่ละก้อนมีด้านบนหนึ่งหน้า รวม 5 ก้อนจึงเห็น 5 หน้า','general','โจทย์ฝึกเชาวน์ปัญญาจัดทำใหม่','spatial','p5','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านมิติสัมพันธ์ ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-017-iq-005','primary','iq','easy','ถ้าวันนี้เป็นวันอังคาร อีก 10 วันจะเป็นวันอะไร?','["วันพฤหัสบดี","วันศุกร์","วันเสาร์","วันอาทิตย์"]'::jsonb,1,'10 วันเท่ากับ 7 วันกับอีก 3 วัน หลังวันอังคาร 3 วันคือวันศุกร์','general','โจทย์ฝึกเชาวน์ปัญญาจัดทำใหม่','logic','p4','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านตรรกะและการนับ ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-017-iq-006','primary','iq','medium','หนังสืออยู่ทางซ้ายของแก้ว และแก้วอยู่ทางซ้ายของแจกัน สิ่งใดอยู่ขวาสุด?','["หนังสือ","แก้ว","แจกัน","สรุปไม่ได้"]'::jsonb,2,'เรียงจากซ้ายไปขวาได้เป็น หนังสือ → แก้ว → แจกัน ดังนั้นแจกันอยู่ขวาสุด','general','โจทย์ฝึกเชาวน์ปัญญาจัดทำใหม่','spatial','p5','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านมิติสัมพันธ์ ไม่ใช่ข้อสอบทางการ','needs_review')
on conflict (id) do update set q=excluded.q,opts=excluded.opts,answer=excluded.answer,why=excluded.why,topic=excluded.topic,grade=excluded.grade,grade_assignment=excluded.grade_assignment,source_type=excluded.source_type,source_url=excluded.source_url,source_year=excluded.source_year,source_note=excluded.source_note,review_status=excluded.review_status;


-- ===== supabase/migrations/018_expand_subtopic_question_bank.sql =====

-- Expand the question bank with clearly tagged subtopic practice items.
-- Reclassify only when the question text contains a strong subject-specific signal.
-- Ambiguous or unsupported items remain in "other" instead of being guessed.

update public.questions
set topic = case
  when subject='math' and q ilike any(array['%อนุพันธ์%','%อินทิกรัล%','%ลิมิต%','%ดิฟเฟอเรนเชียล%']) then 'calculus'
  when subject='math' and q ilike any(array['%เมทริกซ์%','%เวกเตอร์%','%ดีเทอร์มิแนนต์%']) then 'linear_algebra'
  when subject='math' and q ilike any(array['%ความน่าจะเป็น%','%ค่าเฉลี่ย%','%มัธยฐาน%','%ฐานนิยม%','%ส่วนเบี่ยงเบน%','%สถิติ%']) then 'statistics'
  when subject='math' and q ilike any(array['%สามเหลี่ยม%','%สี่เหลี่ยม%','%วงกลม%','%พื้นที่%','%มุม%','%ปริมาตร%','%พีทาโกรัส%','%เส้นรอบรูป%']) then 'geometry'
  when subject='math' and q ilike any(array['%สมการ%','%พหุนาม%','%ฟังก์ชัน%','%อัตราส่วน%','%ร้อยละ%','%เลขยกกำลัง%','%ลอการิทึม%']) then 'algebra'
  when subject='math' and q ilike any(array['%จำนวนเฉพาะ%','%เศษส่วน%','%รากที่สอง%','%บวก%','%ลบ%','%คูณ%','%หาร%','%ห.ร.ม.%','%ค.ร.น.%']) then 'arithmetic'
  when subject='science' and q ilike any(array['%เซลล์%','%พืช%','%สัตว์%','%ชีว%','%DNA%','%เอนไซม์%','%ระบบนิเวศ%','%สังเคราะห์ด้วยแสง%','%ผู้ผลิต%','%พันธุกรรม%']) then 'biology'
  when subject='science' and q ilike any(array['%กรด%','%เบส%','%สารละลาย%','%ธาตุ%','%ปฏิกิริยาเคมี%','%พันธะเคมี%','%สูตรเคมี%','%H₂O%','%สารประกอบ%']) then 'chemistry'
  when subject='science' and q ilike any(array['%แรง%','%นิวตัน%','%พลังงาน%','%ความเร่ง%','%การเคลื่อนที่%','%คลื่น%','%ไฟฟ้า%','%ความต้านทาน%','%โอห์ม%','%กระแสไฟฟ้า%','%แม่เหล็ก%','%เสียง%']) then 'physics'
  when subject='science' and q ilike any(array['%ดาว%','%โลก%','%ดวงอาทิตย์%','%ดวงจันทร์%','%จักรวาล%','%อวกาศ%','%บรรยากาศ%','%หิน%','%วัฏจักรน้ำ%','%แผ่นธรณี%']) then 'earth_space'
  when subject='english' and q ilike any(array['%read the passage%','%according to the passage%','%main idea%','%อ่านข้อความ%','%passage%','%paragraph%']) then 'reading'
  when subject='english' and q ilike any(array['%write%','%writing%','%compose%','%paragraph writing%','%email%','%letter%']) then 'writing'
  when subject='english' and q ilike any(array['%meaning%','%synonym%','%antonym%','%opposite%','%closest in meaning%','%vocabulary%','%idiom%']) then 'vocabulary'
  when subject='english' and q ilike any(array['%tense%','%verb%','%grammar%','%article%','%preposition%','%passive%','%plural%','%conditional%','%sentence%','%choose the correct form%']) then 'grammar'
  when subject='thai' and q ilike any(array['%จับใจความ%','%ใจความสำคัญ%','%สรุปความ%','%อ่านแล้วตอบ%','%อ่านข้อความ%']) then 'reading_th'
  when subject='thai' and q ilike any(array['%วรรณคดี%','%วรรณกรรม%','%ร้อยกรอง%','%กลอน%','%โคลง%','%ภาพพจน์%','%อุปมา%','%อุปลักษณ์%']) then 'literature'
  when subject='thai' and q ilike any(array['%คำพ้อง%','%คำควบกล้ำ%','%คำซ้อน%','%คำราชาศัพท์%','%ประโยค%','%อักษรนำ%','%สำนวน%','%ชนิดของคำ%','%คำเป็นคำตาย%']) then 'grammar_th'
  when subject='social' and q ilike any(array['%สุโขทัย%','%อยุธยา%','%รัตนโกสินทร์%','%ประวัติศาสตร์%','%สงคราม%','%พ.ศ.%','%ศักราช%']) then 'history'
  when subject='social' and q ilike any(array['%ภูมิประเทศ%','%ภูมิศาสตร์%','%แผนที่%','%ทวีป%','%แม่น้ำ%','%เส้นศูนย์สูตร%','%ภูมิอากาศ%','%ละติจูด%','%ลองจิจูด%']) then 'geography'
  when subject='social' and q ilike any(array['%อุปสงค์%','%อุปทาน%','%เศรษฐ%','%GDP%','%เงินเฟ้อ%','%ต้นทุนค่าเสียโอกาส%','%ภาษี%','%ตลาด%']) then 'economics'
  when subject='social' and q ilike any(array['%รัฐธรรมนูญ%','%หน้าที่พลเมือง%','%สิทธิ%','%รัฐบาล%','%ประชาธิปไตย%','%อาเซียน%','%กฎหมาย%','%การเลือกตั้ง%']) then 'civics'
  when subject='iq' and q ilike any(array['%ลำดับ%','%อนุกรม%','%รูปแบบตัวเลข%','%จำนวนถัดไป%','%sequence%']) then 'patterns'
  when subject='iq' and q ilike any(array['%ตรรก%','%เหตุผล%','%เงื่อนไข%','%ข้อสรุป%','%logic%']) then 'logic'
  when subject='iq' and q ilike any(array['%ลูกบาศก์%','%มิติสัมพันธ์%','%ภาพหมุน%','%ด้านซ้าย%','%ด้านขวา%','%มองจากด้าน%','%พับกระดาษ%']) then 'spatial'
  else topic
end
where subject in ('math','science','english','thai','social','iq');

-- Enforce the subject/topic contract; never let a topic from another subject leak into a filter.
update public.questions
set topic='other'
where (subject='math' and topic not in ('arithmetic','algebra','geometry','statistics','calculus','linear_algebra','other'))
   or (subject='science' and topic not in ('biology','chemistry','physics','earth_space','other'))
   or (subject='english' and topic not in ('vocabulary','grammar','reading','writing','other'))
   or (subject='thai' and topic not in ('grammar_th','reading_th','literature','other'))
   or (subject='social' and topic not in ('history','geography','civics','economics','other'))
   or (subject='iq' and topic not in ('patterns','logic','spatial','other'));

-- Additional original practice questions, distributed across the actual subtopics.
insert into public.questions
(id,level,subject,difficulty,q,opts,answer,why,exam_track,exam_source,topic,grade,grade_assignment,source_type,source_url,source_year,source_note,review_status)
values
('practice-018-math-001','primary','math','easy','เศษส่วน 2/5 + 1/5 มีค่าเท่าใด?','["2/5","3/5","3/10","1"]'::jsonb,1,'ตัวส่วนเท่ากัน จึงบวกตัวเศษ 2 + 1 ได้ 3/5','general','โจทย์ฝึกใหม่','arithmetic','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อเลขคณิต ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-math-002','primary','math','medium','ถ้า 3x + 5 = 20 แล้ว x เท่ากับเท่าใด?','["3","5","7","15"]'::jsonb,1,'ลบ 5 ทั้งสองข้างได้ 3x = 15 แล้วหาร 3 ได้ x = 5','general','โจทย์ฝึกใหม่','algebra','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อพีชคณิต ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-math-003','primary','math','easy','รูปสามเหลี่ยมมีฐาน 8 ซม. และสูง 5 ซม. มีพื้นที่เท่าใด?','["13","20","40","80"]'::jsonb,1,'พื้นที่สามเหลี่ยม = 1/2 × ฐาน × สูง = 20 ตารางเซนติเมตร','general','โจทย์ฝึกใหม่','geometry','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อเรขาคณิต ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-math-004','primary','math','medium','ข้อมูล 2, 3, 3, 5, 7 มีฐานนิยมเป็นจำนวนใด?','["2","3","5","7"]'::jsonb,1,'เลข 3 ปรากฏบ่อยที่สุด จึงเป็นฐานนิยม','general','โจทย์ฝึกใหม่','statistics','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อสถิติ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-math-005','university','math','hard','เมทริกซ์เอกลักษณ์ขนาด 2×2 มีสมาชิกบนแนวทแยงหลักเป็นค่าใด?','["0 และ 0","1 และ 1","1 และ 0","0 และ 1"]'::jsonb,1,'เมทริกซ์เอกลักษณ์มี 1 บนแนวทแยงหลักและ 0 ตำแหน่งอื่น','general','โจทย์ฝึกใหม่','linear_algebra','u1','difficulty_estimate','generated_practice','https://www.mytcas.com/answers/',2026,'แต่งใหม่เพื่อฝึกหัวข้อพีชคณิตเชิงเส้น ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-math-006','university','math','hard','ถ้า f(x)=x² แล้วอนุพันธ์ f′(x) เท่ากับข้อใด?','["x","2x","x²","2"]'::jsonb,1,'ใช้กฎกำลัง d(xⁿ)/dx = nxⁿ⁻¹ จึงได้ 2x','general','โจทย์ฝึกใหม่','calculus','u1','difficulty_estimate','generated_practice','https://www.mytcas.com/answers/',2026,'แต่งใหม่เพื่อฝึกหัวข้อแคลคูลัส ไม่ใช่ข้อสอบจริง','needs_review'),

('practice-018-science-001','primary','science','easy','อวัยวะใดของพืชทำหน้าที่ดูดน้ำและแร่ธาตุจากดินเป็นหลัก?','["ใบ","ดอก","ราก","ผล"]'::jsonb,2,'รากทำหน้าที่ดูดน้ำและแร่ธาตุจากดิน','general','โจทย์ฝึกใหม่','biology','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อชีววิทยา ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-science-002','primary','science','medium','สารใดมีค่า pH น้อยกว่า 7 และจัดเป็นกรด?','["น้ำสบู่","น้ำมะนาว","น้ำกลั่น","สารละลายเบกกิ้งโซดา"]'::jsonb,1,'สารละลายกรดมีค่า pH ต่ำกว่า 7 น้ำมะนาวมีกรดซิตริก','general','โจทย์ฝึกใหม่','chemistry','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อเคมี ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-science-003','primary','science','easy','หน่วย SI ของแรงคือข้อใด?','["จูล","วัตต์","นิวตัน","แอมแปร์"]'::jsonb,2,'แรงมีหน่วย SI เป็นนิวตัน (N)','general','โจทย์ฝึกใหม่','physics','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อฟิสิกส์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-science-004','primary','science','medium','โลกใช้เวลาประมาณเท่าใดในการโคจรรอบดวงอาทิตย์ครบหนึ่งรอบ?','["24 ชั่วโมง","30 วัน","365 วัน","12 ชั่วโมง"]'::jsonb,2,'โลกใช้เวลาประมาณ 365 วัน หรือ 1 ปีในการโคจรรอบดวงอาทิตย์','general','โจทย์ฝึกใหม่','earth_space','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อโลกและอวกาศ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-science-005','secondary','science','medium','หน่วยพื้นฐานที่เล็กที่สุดซึ่งยังคงสมบัติของธาตุคืออะไร?','["โมเลกุล","อะตอม","เซลล์","สารละลาย"]'::jsonb,1,'อะตอมเป็นหน่วยพื้นฐานของธาตุที่ยังคงสมบัติทางเคมีของธาตุนั้น','general','โจทย์ฝึกใหม่','chemistry','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อเคมี ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-science-006','secondary','science','medium','หากระบบนิเวศมีผู้ผลิตลดลงมาก สิ่งใดมีแนวโน้มได้รับผลกระทบเป็นลำดับแรก?','["ผู้บริโภคที่กินพืช","หินและแร่","แสงอาทิตย์","แกนโลก"]'::jsonb,0,'ผู้บริโภคอันดับแรกพึ่งพาพลังงานจากผู้ผลิตโดยตรง','general','โจทย์ฝึกใหม่','biology','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหัวข้อชีววิทยา ไม่ใช่ข้อสอบจริง','needs_review'),

('practice-018-english-001','primary','english','easy','Choose the correct sentence.','["He go to school.","He goes to school.","He going to school.","He gone to school."]'::jsonb,1,'For he/she/it in the present simple, add -s or -es to the verb','general','โจทย์ฝึกใหม่','grammar','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'Original practice item for grammar; not an official exam question','needs_review'),
('practice-018-english-002','primary','english','easy','Which word is a synonym of “rapid”?','["slow","quick","weak","late"]'::jsonb,1,'Rapid means fast or quick','general','โจทย์ฝึกใหม่','vocabulary','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'Original practice item for vocabulary; not an official exam question','needs_review'),
('practice-018-english-003','primary','english','medium','Read: “Mina waters the plants every morning.” What does Mina do every morning?','["She waters the plants.","She buys flowers.","She cuts the trees.","She cleans the room."]'::jsonb,0,'The sentence directly says that Mina waters the plants every morning','general','โจทย์ฝึกใหม่','reading','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'Original practice item for reading; not an official exam question','needs_review'),
('practice-018-english-004','secondary','english','medium','Which sentence is the most appropriate opening for a formal email?','["Hey! What’s up?","Dear Ms. Lee,","Yo, listen.","See ya!"]'::jsonb,1,'“Dear Ms. Lee,” is a conventional polite salutation for a formal email','general','โจทย์ฝึกใหม่','writing','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'Original practice item for writing; not an official exam question','needs_review'),
('practice-018-english-005','primary','english','easy','Choose the correct article: “I saw ___ elephant.”','["a","an","the","no article"]'::jsonb,1,'Use “an” before a vowel sound; elephant begins with a vowel sound','general','โจทย์ฝึกใหม่','grammar','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'Original practice item for grammar; not an official exam question','needs_review'),
('practice-018-english-006','secondary','english','medium','Which word is closest in meaning to “generous”?','["selfish","kind and willing to give","angry","careless"]'::jsonb,1,'Generous describes someone willing to give or share freely','general','โจทย์ฝึกใหม่','vocabulary','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'Original practice item for vocabulary; not an official exam question','needs_review'),

('practice-018-thai-001','primary','thai','easy','คำว่า “แมว” เป็นคำชนิดใด?','["คำนาม","คำกริยา","คำวิเศษณ์","คำบุพบท"]'::jsonb,0,'แมวเป็นชื่อสัตว์ จึงเป็นคำนาม','general','โจทย์ฝึกใหม่','grammar_th','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหลักภาษาไทย ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-thai-002','primary','thai','medium','อ่านข้อความ “ต้นไม้ช่วยให้ร่มเงาและดูดซับคาร์บอนไดออกไซด์” ใจความสำคัญคือข้อใด?','["ต้นไม้มีประโยชน์ต่อสิ่งแวดล้อม","ต้นไม้ทุกชนิดสูงเท่ากัน","ต้นไม้ไม่ต้องการน้ำ","ต้นไม้มีเฉพาะในป่า"]'::jsonb,0,'ข้อความกล่าวถึงประโยชน์ของต้นไม้ต่อสิ่งแวดล้อมเป็นหลัก','general','โจทย์ฝึกใหม่','reading_th','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกการอ่านจับใจความ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-thai-003','secondary','thai','medium','ข้อใดเป็นคำอุปลักษณ์?','["เธอวิ่งเร็วเหมือนลม","เขาคือเสาหลักของครอบครัว","เสียงดังราวกับฟ้าผ่า","ขาวเหมือนสำลี"]'::jsonb,1,'“เขาคือเสาหลัก” เปรียบโดยตรงว่าเป็นเสาหลัก โดยไม่ใช้คำเชื่อมแบบอุปมา','general','โจทย์ฝึกใหม่','literature','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกวรรณศิลป์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-thai-004','primary','thai','easy','คำใดเป็นคำกริยาในประโยค “นกบินบนท้องฟ้า”?','["นก","บิน","บน","ท้องฟ้า"]'::jsonb,1,'บินแสดงอาการหรือการกระทำ จึงเป็นคำกริยา','general','โจทย์ฝึกใหม่','grammar_th','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหลักภาษาไทย ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-thai-005','secondary','thai','medium','ข้อใดเป็นลักษณะเด่นของกลอนสุภาพ?','["หนึ่งบทมี 2 วรรค","หนึ่งบทมี 4 วรรค","ไม่มีสัมผัส","ใช้คำได้ไม่จำกัดจำนวน"]'::jsonb,1,'กลอนสุภาพหนึ่งบทมี 4 วรรค และมีแบบแผนสัมผัส','general','โจทย์ฝึกใหม่','literature','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกวรรณคดีและคำประพันธ์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-thai-006','primary','thai','easy','คำว่า “กาล” ในคู่คำ “การ–กาล” มีความหมายเกี่ยวกับข้อใด?','["เวลา","บ้าน","อาหาร","การเดิน"]'::jsonb,0,'กาลหมายถึงเวลา ส่วนการหมายถึงงานหรือการกระทำ','general','โจทย์ฝึกใหม่','grammar_th','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกคำพ้องเสียงและความหมาย ไม่ใช่ข้อสอบจริง','needs_review'),

('practice-018-social-001','primary','social','easy','กรุงศรีอยุธยาเป็นราชธานีของไทยในช่วงใด?','["สมัยอยุธยา","สมัยสุโขทัย","สมัยธนบุรี","สมัยรัตนโกสินทร์"]'::jsonb,0,'กรุงศรีอยุธยาเป็นศูนย์กลางการปกครองในสมัยอยุธยา','general','โจทย์ฝึกใหม่','history','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกประวัติศาสตร์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-social-002','primary','social','easy','เครื่องมือใดเหมาะสำหรับแสดงตำแหน่งและลักษณะพื้นที่บนพื้นผิวโลก?','["แผนที่","พจนานุกรม","ปฏิทิน","นาฬิกา"]'::jsonb,0,'แผนที่ใช้แสดงตำแหน่งและข้อมูลลักษณะทางภูมิศาสตร์','general','โจทย์ฝึกใหม่','geography','p4','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกภูมิศาสตร์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-social-003','secondary','social','medium','การเลือกตั้งมีความสำคัญต่อระบอบประชาธิปไตยอย่างไร?','["เปิดโอกาสให้ประชาชนเลือกผู้แทน","ทำให้ไม่ต้องมีกฎหมาย","ยกเลิกสิทธิประชาชน","ให้คนคนเดียวตัดสินใจทุกเรื่อง"]'::jsonb,0,'การเลือกตั้งเป็นช่องทางให้ประชาชนมีส่วนร่วมเลือกผู้แทนทางการเมือง','general','โจทย์ฝึกใหม่','civics','m2','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกหน้าที่พลเมือง ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-social-004','secondary','social','medium','หากราคาสินค้าสูงขึ้นและปัจจัยอื่นคงที่ ปริมาณเสนอขายโดยทั่วไปมีแนวโน้มอย่างไร?','["ลดลง","เพิ่มขึ้น","เป็นศูนย์","ไม่เกี่ยวข้องกัน"]'::jsonb,1,'ตามกฎอุปทาน ราคาที่สูงขึ้นจูงใจให้ผู้ผลิตเสนอขายมากขึ้น เมื่อปัจจัยอื่นคงที่','general','โจทย์ฝึกใหม่','economics','m3','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกเศรษฐศาสตร์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-social-005','primary','social','easy','เส้นเมริเดียนแรกมีค่าองศาลองจิจูดเท่าใด?','["0 องศา","90 องศาเหนือ","180 องศา","90 องศาใต้"]'::jsonb,0,'เส้นเมริเดียนแรกหรือกรีนิชเป็นเส้นลองจิจูด 0 องศา','general','โจทย์ฝึกใหม่','geography','p5','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกภูมิศาสตร์ ไม่ใช่ข้อสอบจริง','needs_review'),
('practice-018-social-006','secondary','social','medium','ภาษีมูลค่าเพิ่มจัดเป็นรายได้ประเภทใดของภาครัฐ?','["รายได้จากภาษีทางอ้อม","เงินกู้ส่วนบุคคล","เงินบริจาคเท่านั้น","รายได้จากการส่งออกของเอกชน"]'::jsonb,0,'ภาษีมูลค่าเพิ่มเป็นภาษีทางอ้อมที่จัดเก็บจากการบริโภคสินค้าและบริการ','general','โจทย์ฝึกใหม่','economics','m3','difficulty_estimate','generated_practice','https://www.niets.or.th/th/catalog/view/630',2025,'แต่งใหม่เพื่อฝึกเศรษฐศาสตร์ ไม่ใช่ข้อสอบจริง','needs_review'),

('practice-018-iq-001','primary','iq','easy','5, 10, 15, 20, ... จำนวนถัดไปคือเท่าใด?','["22","24","25","30"]'::jsonb,2,'ลำดับเพิ่มครั้งละ 5 ดังนั้นจำนวนถัดไปคือ 25','general','โจทย์ฝึกใหม่','patterns','p4','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านรูปแบบตัวเลข ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-018-iq-002','primary','iq','medium','ถ้าทุก A เป็น B และทุก B เป็น C ข้อสรุปใดถูกต้อง?','["ทุก A เป็น C","ทุก C เป็น A","ไม่มี A เป็น C","สรุปไม่ได้ว่า A เกี่ยวกับ C"]'::jsonb,0,'ความเป็นสมาชิกถ่ายทอดผ่าน B ได้ ดังนั้นทุก A จึงเป็น C','general','โจทย์ฝึกใหม่','logic','p5','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านตรรกศาสตร์ ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-018-iq-003','primary','iq','easy','รูปสี่เหลี่ยมจัตุรัสมีด้านเท่ากัน 4 ด้าน หากหมุน 90 องศา รูปร่างจะเปลี่ยนหรือไม่?','["เปลี่ยนเป็นวงกลม","ยังเป็นสี่เหลี่ยมจัตุรัส","เปลี่ยนเป็นสามเหลี่ยม","บอกไม่ได้"]'::jsonb,1,'การหมุนเปลี่ยนทิศทางแต่ไม่เปลี่ยนรูปร่างหรือชนิดของรูป','general','โจทย์ฝึกใหม่','spatial','p4','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านมิติสัมพันธ์ ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-018-iq-004','secondary','iq','medium','3, 6, 12, 24, ... จำนวนถัดไปคือเท่าใด?','["30","36","48","60"]'::jsonb,2,'แต่ละพจน์คูณ 2 ดังนั้น 24 × 2 = 48','general','โจทย์ฝึกใหม่','patterns','m1','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านรูปแบบตัวเลข ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-018-iq-005','secondary','iq','medium','ถ้าประโยค “ถ้าฝนตก ถนนจะเปียก” เป็นจริง และถนนไม่เปียก ข้อสรุปใดสมเหตุสมผลตามเงื่อนไข?','["ฝนตก","ฝนไม่ตก","ถนนเปียก","สรุปอะไรไม่ได้"]'::jsonb,1,'ใช้ modus tollens: เมื่อผลที่ตามมาไม่เกิด เงื่อนไขตั้งต้นย่อมไม่เกิดภายใต้โจทย์นี้','general','โจทย์ฝึกใหม่','logic','m2','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านตรรกศาสตร์ ไม่ใช่ข้อสอบทางการ','needs_review'),
('practice-018-iq-006','secondary','iq','medium','ลูกบาศก์มีทั้งหมดกี่หน้า?','["4","5","6","8"]'::jsonb,2,'ลูกบาศก์มีหน้ารูปสี่เหลี่ยมจัตุรัสทั้งหมด 6 หน้า','general','โจทย์ฝึกใหม่','spatial','m2','difficulty_estimate','generated_practice',null,null,'โจทย์ฝึกใหม่ด้านมิติสัมพันธ์ ไม่ใช่ข้อสอบทางการ','needs_review')
on conflict (id) do update set
  q=excluded.q,opts=excluded.opts,answer=excluded.answer,why=excluded.why,
  topic=excluded.topic,grade=excluded.grade,grade_assignment=excluded.grade_assignment,
  source_type=excluded.source_type,source_url=excluded.source_url,source_year=excluded.source_year,
  source_note=excluded.source_note,review_status=excluded.review_status;


-- ===== supabase/migrations/019_exam_question_bank.sql =====

-- Solomon Exam Bank upgrade (migration 019)
-- Run after existing migrations 001-018. Safe to run more than once.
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
  check (grade_assignment in ('explicit','difficulty_estimate','unspecified','curriculum_verified','teacher_assigned'));
alter table public.questions drop constraint if exists questions_source_type_check;
alter table public.questions add constraint questions_source_type_check
  check (source_type in ('official_verified','adapted_with_source','generated_practice'));
alter table public.questions drop constraint if exists questions_review_status_check;
alter table public.questions add constraint questions_review_status_check
  check (review_status in ('approved','needs_review','rejected','content_reviewed','answer_reviewed','verified_source'));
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
  ) not valid;
alter table public.questions drop constraint if exists questions_official_source_check;
alter table public.questions add constraint questions_official_source_check
  check (source_type<>'official_verified' or source_url is not null) not valid;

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


-- ===== supabase/migrations/020_exam_question_bank_seed.sql =====

-- Solomon Exam Bank sample set (migration 020)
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


-- ===== supabase/migrations/021_physics_question_bank.sql =====

-- Migration 021: a large, strictly categorized Physics practice bank.
-- Every item below is original practice material, not copied from official exams.
-- 50 questions; 0-based answer indexes; all items are tagged science/physics/general.
begin;

-- Conservative cleanup: a question stays in Physics only when its wording contains
-- an explicit physics concept. Ambiguous records are moved to "other", never guessed.
update public.questions
set topic='other', updated_at=now()
where subject='science' and topic='physics'
  and not (q ilike any(array[
    '%หน่วย SI ของแรง%','%แรงโน้มถ่วง%','%แรงเสียดทาน%','%แรงลัพธ์%','%แรงกิริยา%','%แรงปฏิกิริยา%',
    '%นิวตัน%','%ความเร็ว%','%อัตราเร็ว%','%ความเร่ง%','%การเคลื่อนที่%','%ระยะทาง%','%การกระจัด%',
    '%โมเมนตัม%','%พลังงานจลน์%','%พลังงานศักย์%','%พลังงานกล%','%งานทางฟิสิกส์%','%กำลัง%',
    '%ความดัน%','%ความหนาแน่น%','%คลื่น%','%ความถี่%','%คาบ%','%ความยาวคลื่น%','%เสียง%',
    '%การสะท้อน%','%การหักเห%','%เลนส์%','%กระจกเว้า%','%กระจกนูน%','%แสง%',
    '%กระแสไฟฟ้า%','%ความต่างศักย์%','%แรงดันไฟฟ้า%','%ความต้านทาน%','%กฎของโอห์ม%',
    '%วงจรไฟฟ้า%','%กำลังไฟฟ้า%','%ประจุไฟฟ้า%','%สนามแม่เหล็ก%','%แม่เหล็กไฟฟ้า%',
    '%การนำความร้อน%','%การพาความร้อน%','%การแผ่รังสีความร้อน%','%ความร้อนจำเพาะ%',
    '%อุณหภูมิ%','%กฎของฮุก%','%แรงสู่ศูนย์กลาง%','%การเคลื่อนที่แบบวงกลม%',
    '%การเคลื่อนที่แนวตรง%','%การตกอย่างเสรี%','%ความเร่งโน้มถ่วง%','%แรงลอยตัว%'
  ]));

insert into public.questions
(id,level,subject,difficulty,q,opts,answer,why,exam_track,grade,grade_assignment,topic,exam_source,source_type,source_url,source_year,source_note,review_status)
values
('sol-phys-021-001','secondary','science','easy','หน่วย SI ของแรงคือข้อใด?','["จูล","นิวตัน","วัตต์","ปาสกาล"]'::jsonb,1,'แรงมีหน่วย SI เป็นนิวตัน (N)','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-002','secondary','science','easy','อัตราเร็วเฉลี่ยคำนวณจากปริมาณใด?','["ระยะทางหารด้วยเวลา","เวลา หารด้วยระยะทาง","มวลคูณความเร่ง","แรงหารด้วยพื้นที่"]'::jsonb,0,'อัตราเร็วเฉลี่ยเท่ากับระยะทางรวม ÷ เวลารวม','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-003','secondary','science','easy','รถเคลื่อนที่ได้ระยะทาง 100 เมตรใน 20 วินาที มีอัตราเร็วเฉลี่ยเท่าใด?','["2 m/s","4 m/s","5 m/s","10 m/s"]'::jsonb,2,'อัตราเร็ว = 100 ÷ 20 = 5 เมตรต่อวินาที','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-004','secondary','science','medium','วัตถุเพิ่มความเร็วจาก 2 เป็น 10 m/s ใน 4 s มีความเร่งเฉลี่ยเท่าใด?','["1 m/s²","2 m/s²","3 m/s²","4 m/s²"]'::jsonb,1,'ความเร่งเฉลี่ย = (10−2) ÷ 4 = 2 m/s²','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-005','secondary','science','easy','กฎความเฉื่อยของนิวตันกล่าวถึงสิ่งใด?','["วัตถุเปลี่ยนความเร็วเสมอ","วัตถุคงสภาพหยุดนิ่งหรือเคลื่อนที่แนวตรงด้วยความเร็วคงตัวเมื่อแรงลัพธ์เป็นศูนย์","แรงเท่ากับมวลหารความเร่ง","พลังงานสูญหายได้เสมอ"]'::jsonb,1,'เมื่อแรงลัพธ์เป็นศูนย์ วัตถุจะรักษาสภาพการเคลื่อนที่เดิมตามกฎข้อที่หนึ่ง','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-006','secondary','science','medium','ตามกฎข้อที่สามของนิวตัน แรงกิริยาและแรงปฏิกิริยามีลักษณะอย่างไร?','["มีทิศเดียวกันและกระทำต่อวัตถุเดียวกัน","มีขนาดเท่ากัน ทิศตรงข้าม และกระทำต่อคนละวัตถุ","แรงปฏิกิริยามีขนาดเป็นศูนย์","เกิดขึ้นคนละเวลาเสมอ"]'::jsonb,1,'แรงทั้งคู่มีขนาดเท่ากัน ทิศตรงข้าม และกระทำต่อวัตถุคนละชิ้น','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-007','secondary','science','easy','แรงเสียดทานมีทิศทางโดยทั่วไปอย่างไรเมื่อเทียบกับการเลื่อนที่สัมพัทธ์ของผิวสัมผัส?','["ทิศเดียวกับการเลื่อนที่เสมอ","ตั้งฉากกับผิวสัมผัสเสมอ","ต้านการเลื่อนที่สัมพัทธ์หรือแนวโน้มการเลื่อนที่","ชี้เข้าหาศูนย์กลางโลกเสมอ"]'::jsonb,2,'แรงเสียดทานต้านการเลื่อนที่สัมพัทธ์หรือแนวโน้มที่จะเลื่อนระหว่างผิวสัมผัส','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-008','secondary','science','easy','ใกล้ผิวโลก ความเร่งโน้มถ่วงมีค่าประมาณเท่าใด?','["0.98 m/s²","4.9 m/s²","9.8 m/s²","98 m/s²"]'::jsonb,2,'ความเร่งโน้มถ่วงใกล้ผิวโลกมีค่าประมาณ 9.8 m/s²','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-009','secondary','science','medium','วัตถุมวล 5 kg อยู่ใกล้ผิวโลก หากใช้ g=9.8 m/s² จะมีน้ำหนักเท่าใด?','["5 N","9.8 N","49 N","98 N"]'::jsonb,2,'น้ำหนัก = mg = 5 × 9.8 = 49 N','general','m1','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-010','secondary','science','medium','ออกแรง 10 N ทำให้วัตถุเคลื่อนที่ไปตามแนวแรง 3 m งานที่ทำมีค่าเท่าใด?','["13 J","20 J","30 J","60 J"]'::jsonb,2,'งาน = แรง × การกระจัดในแนวแรง = 10 × 3 = 30 J','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-011','secondary','science','medium','เครื่องจักรทำงาน 120 J ในเวลา 4 s มีกำลังเฉลี่ยเท่าใด?','["20 W","30 W","40 W","480 W"]'::jsonb,1,'กำลัง = งาน ÷ เวลา = 120 ÷ 4 = 30 W','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-012','secondary','science','medium','วัตถุมวล 2 kg เคลื่อนที่ด้วยอัตราเร็ว 3 m/s มีพลังงานจลน์เท่าใด?','["3 J","6 J","9 J","18 J"]'::jsonb,2,'พลังงานจลน์ = ½mv² = ½ × 2 × 3² = 9 J','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-013','secondary','science','medium','วัตถุมวล 2 kg อยู่สูงจากพื้น 5 m หากใช้ g=10 m/s² พลังงานศักย์โน้มถ่วงเท่าใด?','["25 J","50 J","100 J","200 J"]'::jsonb,2,'พลังงานศักย์โน้มถ่วง = mgh = 2 × 10 × 5 = 100 J','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-014','secondary','science','medium','แรง 100 N กระทำตั้งฉากบนพื้นที่ 2 m² ทำให้เกิดความดันเท่าใด?','["25 Pa","50 Pa","100 Pa","200 Pa"]'::jsonb,1,'ความดัน = แรง ÷ พื้นที่ = 100 ÷ 2 = 50 Pa','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-015','secondary','science','medium','วัตถุมีมวล 200 g และปริมาตร 50 cm³ มีความหนาแน่นเท่าใด?','["2 g/cm³","4 g/cm³","10 g/cm³","250 g/cm³"]'::jsonb,1,'ความหนาแน่น = มวล ÷ ปริมาตร = 200 ÷ 50 = 4 g/cm³','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-016','secondary','science','medium','วัตถุมวล 2 kg เคลื่อนที่ด้วยความเร็ว 4 m/s มีโมเมนตัมเท่าใด?','["2 kg·m/s","4 kg·m/s","8 kg·m/s","16 kg·m/s"]'::jsonb,2,'โมเมนตัม = มวล × ความเร็ว = 2 × 4 = 8 kg·m/s','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-017','secondary','science','medium','คลื่นมีความถี่ 5 Hz และความยาวคลื่น 2 m อัตราเร็วคลื่นเท่าใด?','["2.5 m/s","7 m/s","10 m/s","20 m/s"]'::jsonb,2,'อัตราเร็วคลื่น = ความถี่ × ความยาวคลื่น = 5 × 2 = 10 m/s','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-018','secondary','science','easy','วัตถุสั่นครบ 20 รอบใน 4 วินาที มีความถี่เท่าใด?','["4 Hz","5 Hz","16 Hz","80 Hz"]'::jsonb,1,'ความถี่ = จำนวนรอบ ÷ เวลา = 20 ÷ 4 = 5 Hz','general','m2','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-019','secondary','science','medium','คลื่นมีความถี่ 10 Hz มีคาบเท่าใด?','["0.01 s","0.1 s","1 s","10 s"]'::jsonb,1,'คาบ = 1 ÷ ความถี่ = 1 ÷ 10 = 0.1 s','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-020','secondary','science','easy','เหตุใดเสียงจึงไม่สามารถเดินทางผ่านสุญญากาศได้?','["ไม่มีตัวกลางให้อนุภาคถ่ายทอดการสั่น","สุญญากาศมีแรงโน้มถ่วงมากเกินไป","เสียงเดินทางได้เฉพาะในน้ำ","คลื่นเสียงเป็นคลื่นแม่เหล็กไฟฟ้า"]'::jsonb,0,'เสียงเป็นคลื่นกล จึงต้องอาศัยตัวกลางในการถ่ายทอดการสั่น','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-021','secondary','science','easy','คลื่นแสงเดินทางได้เร็วที่สุดในตัวกลางใด?','["น้ำ","แก้ว","อากาศ","สุญญากาศ"]'::jsonb,3,'แสงมีอัตราเร็วสูงสุดในสุญญากาศ ประมาณ 3×10⁸ m/s','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-022','secondary','science','medium','ตามกฎการสะท้อน มุมตกกระทบวัดจากเส้นปกติสัมพันธ์กับมุมสะท้อนอย่างไร?','["มุมตกกระทบมากกว่าสองเท่า","มุมตกกระทบเท่ากับมุมสะท้อน","มุมสะท้อนเป็นศูนย์เสมอ","ผลรวมของมุมเท่ากับ 180 องศา"]'::jsonb,1,'กฎการสะท้อนระบุว่ามุมตกกระทบเท่ากับมุมสะท้อนเมื่อวัดจากเส้นปกติ','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-023','secondary','science','medium','เลนส์นูนมีสมบัติสำคัญอย่างไรต่อแสงที่ขนานกับแกนหลัก?','["ทำให้แสงขนานแยกออกจากกัน","รวมแสงให้ลู่เข้าหาจุดโฟกัส","ดูดกลืนแสงทั้งหมด","เปลี่ยนแสงเป็นเสียง"]'::jsonb,1,'เลนส์นูนเป็นเลนส์รวมแสง ทำให้รังสีขนานลู่เข้าหาจุดโฟกัส','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-024','secondary','science','easy','หน่วย SI ของกระแสไฟฟ้าคือข้อใด?','["โวลต์","โอห์ม","แอมแปร์","วัตต์"]'::jsonb,2,'กระแสไฟฟ้ามีหน่วย SI เป็นแอมแปร์ (A)','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-025','secondary','science','easy','หน่วย SI ของความต่างศักย์ไฟฟ้าคือข้อใด?','["แอมแปร์","โวลต์","โอห์ม","คูลอมบ์"]'::jsonb,1,'ความต่างศักย์ไฟฟ้ามีหน่วยเป็นโวลต์ (V)','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-026','secondary','science','easy','หน่วยของความต้านทานไฟฟ้าคือข้อใด?','["วัตต์","คูลอมบ์","โอห์ม","โวลต์"]'::jsonb,2,'ความต้านทานไฟฟ้ามีหน่วยเป็นโอห์ม (Ω)','general','m3','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-027','secondary','science','medium','ตัวต้านทาน 4 Ω ต่อกับแหล่งจ่าย 12 V มีกระแสไฟฟ้าเท่าใด?','["2 A","3 A","4 A","48 A"]'::jsonb,1,'กฎของโอห์ม I=V/R=12/4=3 A','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-028','secondary','science','medium','วงจรไฟฟ้าแบบอนุกรมมีปริมาณใดเท่ากันในอุปกรณ์ทุกชิ้น?','["กระแสไฟฟ้า","ความต่างศักย์","ความต้านทาน","กำลังไฟฟ้า"]'::jsonb,0,'วงจรอนุกรมมีกระแสไฟฟ้าเท่ากันตลอดเส้นทาง','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-029','secondary','science','medium','วงจรไฟฟ้าแบบขนานมีปริมาณใดเท่ากันระหว่างแต่ละแขนง?','["กระแสไฟฟ้าเสมอ","ความต่างศักย์ไฟฟ้า","ความต้านทานรวม","ประจุสะสมทั้งหมด"]'::jsonb,1,'แต่ละแขนงของวงจรขนานต่อคร่อมจุดร่วมเดียวกัน จึงมีความต่างศักย์เท่ากัน','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-030','secondary','science','medium','อุปกรณ์ใช้ความต่างศักย์ 12 V และกระแส 2 A มีกำลังไฟฟ้าเท่าใด?','["6 W","12 W","24 W","48 W"]'::jsonb,2,'กำลังไฟฟ้า P=VI=12×2=24 W','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-031','secondary','science','medium','มีกระแสไฟฟ้า 2 A ไหลผ่านตัวนำเป็นเวลา 5 s มีประจุไฟฟ้าผ่านหน้าตัดเท่าใด?','["2 C","5 C","10 C","25 C"]'::jsonb,2,'ประจุ Q=It=2×5=10 C','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-032','secondary','science','easy','เมื่อนำขั้วแม่เหล็กชนิดเดียวกันเข้าใกล้กัน จะเกิดอะไรขึ้น?','["ดูดกัน","ผลักกัน","ไม่มีแรงระหว่างกัน","หลอมละลาย"]'::jsonb,1,'ขั้วแม่เหล็กชนิดเดียวกันผลักกัน ส่วนขั้วต่างชนิดดึงดูดกัน','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-033','secondary','science','medium','หากเพิ่มจำนวนรอบของขดลวดและเพิ่มกระแสไฟฟ้าในแม่เหล็กไฟฟ้า โดยปัจจัยอื่นคงเดิม สนามแม่เหล็กมีแนวโน้มอย่างไร?','["อ่อนลง","เข้มขึ้น","หายไปทันที","ไม่เปลี่ยนแปลงแน่นอน"]'::jsonb,1,'จำนวนรอบขดลวดและกระแสที่มากขึ้นช่วยเพิ่มความเข้มสนามแม่เหล็กของแม่เหล็กไฟฟ้า','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-034','secondary','science','easy','การเกิดไฟฟ้าสถิตจากการถูวัตถุเกี่ยวข้องกับการถ่ายโอนสิ่งใดระหว่างวัตถุ?','["โปรตอนระหว่างนิวเคลียส","อิเล็กตรอน","นิวตรอน","อะตอมทั้งก้อนทุกกรณี"]'::jsonb,1,'การถูทำให้อิเล็กตรอนถ่ายโอนระหว่างผิววัตถุ จึงเกิดประจุไฟฟ้าสถิต','general','m4','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-035','secondary','science','easy','การถ่ายโอนความร้อนโดยการนำเกิดเด่นชัดในสถานการณ์ใด?','["ความร้อนผ่านแท่งโลหะจากปลายหนึ่งไปอีกปลาย","ลมร้อนลอยตัวขึ้น","ความร้อนจากดวงอาทิตย์มายังโลก","คลื่นวิทยุเดินทางในอวกาศ"]'::jsonb,0,'การนำความร้อนถ่ายโอนพลังงานผ่านการสัมผัสระหว่างอนุภาค โดยเด่นในของแข็ง','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-036','secondary','science','easy','การพาความร้อนเกิดจากกระบวนการใด?','["การเคลื่อนที่เป็นมวลของของไหล","การส่งผ่านโดยคลื่นแม่เหล็กไฟฟ้าเท่านั้น","การสัมผัสโดยตรงของของแข็งเท่านั้น","การสะท้อนของเสียง"]'::jsonb,0,'การพาความร้อนเกิดจากการเคลื่อนที่หมุนเวียนของของไหล เช่น อากาศหรือน้ำ','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-037','secondary','science','easy','การแผ่รังสีความร้อนแตกต่างจากการนำและการพาอย่างไร?','["ต้องมีของแข็งสัมผัสกัน","ต้องมีของไหลเสมอ","ถ่ายโอนพลังงานได้โดยไม่ต้องอาศัยตัวกลาง","เกิดได้เฉพาะในน้ำ"]'::jsonb,2,'การแผ่รังสีใช้คลื่นแม่เหล็กไฟฟ้า จึงเดินทางผ่านสุญญากาศได้','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-038','secondary','science','hard','น้ำมวล 2 kg มีความร้อนจำเพาะ 4,200 J/(kg·°C) และอุณหภูมิเพิ่ม 5°C ต้องรับพลังงานความร้อนเท่าใด?','["4,200 J","21,000 J","42,000 J","84,000 J"]'::jsonb,2,'Q=mcΔT=2×4,200×5=42,000 J','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-039','secondary','science','medium','อุณหภูมิ 0°C มีค่าใกล้เคียงเท่าใดในหน่วยเคลวิน?','["0 K","100 K","273 K","373 K"]'::jsonb,2,'การแปลงโดยประมาณ K=°C+273 จึงได้ 273 K','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-040','secondary','science','easy','น้ำบริสุทธิ์เดือดที่อุณหภูมิประมาณเท่าใด ณ ความดันบรรยากาศมาตรฐาน?','["0°C","50°C","100°C","150°C"]'::jsonb,2,'ที่ความดัน 1 บรรยากาศ น้ำบริสุทธิ์เดือดประมาณ 100°C','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-041','secondary','science','medium','เมื่อความถี่ของเสียงเพิ่มขึ้น โดยแอมพลิจูดคงเดิม ผู้ฟังรับรู้การเปลี่ยนแปลงใดเป็นหลัก?','["เสียงแหลมขึ้น","เสียงดังขึ้นเสมอ","เสียงเดินทางเร็วขึ้นในอากาศ","เสียงกลายเป็นคลื่นตามขวาง"]'::jsonb,0,'ความถี่สัมพันธ์กับระดับเสียงสูงต่ำ ความถี่มากทำให้เสียงแหลมขึ้น','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-042','secondary','science','medium','หากแอมพลิจูดของคลื่นเสียงเพิ่มขึ้น โดยความถี่คงเดิม ผู้ฟังมักรับรู้สิ่งใด?','["เสียงทุ้มลง","เสียงดังขึ้น","เสียงมีความถี่เป็นศูนย์","เสียงเดินทางในสุญญากาศได้"]'::jsonb,1,'แอมพลิจูดของคลื่นเสียงสัมพันธ์กับความเข้มและการรับรู้ความดัง','general','m5','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-043','secondary','science','easy','ความยาวคลื่นวัดระยะระหว่างจุดใดที่มีเฟสตรงกันและอยู่ติดกัน?','["สันคลื่นถึงสันคลื่นถัดไป","สันคลื่นถึงท้องคลื่นถัดไป","จุดใดก็ได้สองจุด","จุดเริ่มต้นถึงจุดสิ้นสุดของตัวกลาง"]'::jsonb,0,'ความยาวคลื่นคือระยะระหว่างจุดที่มีเฟสเดียวกันที่อยู่ติดกัน เช่น สันคลื่นถึงสันคลื่น','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-044','secondary','science','medium','คลื่นตามขวางมีทิศการสั่นของอนุภาคตัวกลางสัมพันธ์กับทิศการเคลื่อนที่ของคลื่นอย่างไร?','["ขนานกัน","ตั้งฉากกัน","สวนทางกันเสมอ","ไม่มีการสั่น"]'::jsonb,1,'คลื่นตามขวางมีการสั่นตั้งฉากกับทิศทางการเคลื่อนที่ของคลื่น','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-045','secondary','science','medium','คลื่นตามยาวมีทิศการสั่นของอนุภาคตัวกลางสัมพันธ์กับทิศการเคลื่อนที่ของคลื่นอย่างไร?','["ตั้งฉากกัน","ขนานกัน","ทำมุม 45 องศาเสมอ","ไม่มีความสัมพันธ์"]'::jsonb,1,'คลื่นตามยาวมีอนุภาคสั่นขนานกับทิศทางที่คลื่นเคลื่อนที่','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-046','secondary','science','medium','การหักเหของแสงเกิดขึ้นเมื่อใด?','["แสงเปลี่ยนทิศทางเมื่อผ่านรอยต่อของตัวกลางที่ทำให้ความเร็วเปลี่ยน","แสงหยุดเคลื่อนที่ทุกครั้ง","แสงสะท้อนกลับในตัวกลางเดิมเท่านั้น","แสงเปลี่ยนเป็นเสียง"]'::jsonb,0,'การหักเหเกิดจากความเร็วแสงเปลี่ยนเมื่อผ่านตัวกลางต่างชนิด ทำให้ทิศทางอาจเปลี่ยน','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-047','secondary','science','medium','กระจกนูนให้ภาพของวัตถุจริงที่มีลักษณะอย่างไรเสมอ?','["ภาพจริง กลับหัว และขยาย","ภาพเสมือน หัวตั้ง และเล็กลง","ภาพจริง หัวตั้ง และเท่ากัน","ภาพเสมือน กลับหัว และขยาย"]'::jsonb,1,'กระจกนูนให้ภาพเสมือน หัวตั้ง และมีขนาดเล็กกว่าวัตถุ','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-048','secondary','science','medium','คานเป็นเครื่องกลอย่างง่ายที่มีองค์ประกอบสำคัญใด?','["จุดหมุน","ขดลวด","เลนส์","ลูกสูบ"]'::jsonb,0,'คานหมุนรอบจุดหมุนหรือจุดรองรับเพื่อช่วยผ่อนแรงหรือเปลี่ยนทิศทางแรง','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-049','secondary','science','hard','ตามกฎของฮุก ภายในขีดจำกัดสภาพยืดหยุ่น แรงที่ใช้ดึงสปริงสัมพันธ์กับระยะยืดอย่างไร?','["แปรผันตรง","แปรผกผัน","ไม่ขึ้นกับระยะยืด","แปรผันตามกำลังสองเสมอ"]'::jsonb,0,'ภายในขีดจำกัดสภาพยืดหยุ่น ขนาดแรงแปรผันตรงกับระยะยืดของสปริง','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-phys-021-050','secondary','science','hard','แรงสู่ศูนย์กลางของวัตถุที่เคลื่อนที่เป็นวงกลมมีทิศทางอย่างไร?','["สัมผัสวงกลมไปข้างหน้า","ออกจากศูนย์กลาง","เข้าสู่ศูนย์กลางของวงกลม","ตั้งฉากกับระนาบวงกลมเสมอ"]'::jsonb,2,'แรงสู่ศูนย์กลางมีทิศเข้าหาศูนย์กลางของเส้นทางวงกลม','general','m6','difficulty_estimate','physics','โจทย์ฝึกฟิสิกส์ Solomon','generated_practice',null,null,'สร้างใหม่เพื่อฝึกฟิสิกส์ ไม่ใช่ข้อสอบทางการ','approved')
on conflict (id) do update set
  level=excluded.level,subject=excluded.subject,difficulty=excluded.difficulty,q=excluded.q,
  opts=excluded.opts,answer=excluded.answer,why=excluded.why,exam_track=excluded.exam_track,
  grade=excluded.grade,grade_assignment=excluded.grade_assignment,topic=excluded.topic,
  exam_source=excluded.exam_source,source_type=excluded.source_type,source_url=excluded.source_url,
  source_year=excluded.source_year,source_note=excluded.source_note,review_status=excluded.review_status,
  updated_at=now();

commit;

-- Verify strict physics category size and answer structure.
select subject,topic,exam_track,level,difficulty,review_status,count(*) as total
from public.questions
where subject='science' and topic='physics'
group by subject,topic,exam_track,level,difficulty,review_status
order by exam_track,level,difficulty,review_status;


-- ===== supabase/migrations/022_all_subject_question_bank.sql =====

-- Migration 022: Expand every non-Physics subject and subtopic with original practice questions.
-- 69 curated questions; generated practice, not official exam content.
-- Existing Physics questions remain in migration 021.
begin;
insert into public.questions
(id,level,subject,difficulty,q,opts,answer,why,exam_track,grade,grade_assignment,topic,exam_source,source_type,source_url,source_year,source_note,review_status)
values
('sol-bank-022-001','primary','math','easy','เศษส่วน 1/2 เท่ากับทศนิยมข้อใด?','["0.2","0.5","1.2","2.0"]'::jsonb,1,'1 ÷ 2 = 0.5','general','p4','explicit','arithmetic','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-002','primary','math','medium','36 ÷ 6 มีค่าเท่าใด?','["5","6","7","8"]'::jsonb,1,'36 หาร 6 ได้ 6','general','p4','explicit','arithmetic','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-003','primary','math','hard','จำนวนใดเป็นจำนวนคู่?','["13","17","20","25"]'::jsonb,2,'20 หารด้วย 2 ลงตัว','general','p4','explicit','arithmetic','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-004','secondary','math','easy','ถ้า x + 5 = 12 แล้ว x เท่ากับเท่าใด?','["5","6","7","8"]'::jsonb,2,'ย้าย 5 ไปอีกข้างได้ x = 12 − 5 = 7','general','m2','explicit','algebra','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-005','secondary','math','medium','นิพจน์ 3a + 2a รวมพจน์ได้เป็นข้อใด?','["5","5a","6a","a"]'::jsonb,1,'พจน์คล้ายกันรวมสัมประสิทธิ์ 3 + 2 = 5','general','m2','explicit','algebra','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-006','secondary','math','hard','ถ้า 2x = 18 แล้ว x เท่ากับเท่าใด?','["7","8","9","10"]'::jsonb,2,'หารทั้งสองข้างด้วย 2 ได้ x = 9','general','m2','explicit','algebra','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-007','primary','math','easy','รูปสามเหลี่ยมมีด้านกี่ด้าน?','["2","3","4","5"]'::jsonb,1,'สามเหลี่ยมมี 3 ด้าน','general','p6','explicit','geometry','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-008','primary','math','medium','ผลรวมมุมภายในของรูปสามเหลี่ยมเท่ากับกี่องศา?','["90","180","270","360"]'::jsonb,1,'ผลรวมมุมภายในสามเหลี่ยมเท่ากับ 180 องศา','general','p6','explicit','geometry','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-009','primary','math','hard','สี่เหลี่ยมจัตุรัสมีด้านทุกด้านเป็นอย่างไร?','["ยาวเท่ากัน","ขนานกันทั้งหมด","โค้ง","ยาวไม่เท่ากัน"]'::jsonb,0,'สี่เหลี่ยมจัตุรัสมีด้านทั้งสี่ยาวเท่ากัน','general','p6','explicit','geometry','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-010','secondary','math','easy','ค่าเฉลี่ยของ 2, 4 และ 6 คือเท่าใด?','["3","4","5","6"]'::jsonb,1,'(2 + 4 + 6) ÷ 3 = 4','general','m3','explicit','statistics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-011','secondary','math','medium','ฐานนิยมหมายถึงข้อใด?','["ค่าที่มากที่สุด","ค่าที่พบน้อยที่สุด","ค่าที่พบถี่ที่สุด","ผลต่างระหว่างค่าสูงสุดกับต่ำสุด"]'::jsonb,2,'ฐานนิยมคือค่าที่ปรากฏบ่อยที่สุด','general','m3','explicit','statistics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-012','secondary','math','hard','มัธยฐานของ 1, 3, 5 คือเท่าใด?','["1","3","4","5"]'::jsonb,1,'เรียงข้อมูลแล้วค่ากลางคือ 3','general','m3','explicit','statistics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-013','university','math','easy','อนุพันธ์ของ f(x)=x² คือข้อใด?','["x","2x","x²","2"]'::jsonb,1,'ใช้กฎกำลัง d(xⁿ)/dx = nxⁿ⁻¹','general','u1','explicit','calculus','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-014','university','math','medium','ปริพันธ์ไม่จำกัดของ 1 dx คือข้อใด?','["1","x + C","x² + C","0"]'::jsonb,1,'ปริพันธ์ของ 1 คือ x + ค่าคงที่','general','u1','explicit','calculus','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-015','university','math','hard','อนุพันธ์ของค่าคงที่ 7 เท่ากับเท่าใด?','["0","1","7","14"]'::jsonb,0,'อนุพันธ์ของค่าคงที่เป็นศูนย์','general','u1','explicit','calculus','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-016','university','math','easy','เวกเตอร์ (1,2) + (3,4) เท่ากับข้อใด?','["(4,6)","(3,8)","(2,2)","(4,4)"]'::jsonb,0,'บวกองค์ประกอบตามตำแหน่ง: (1+3, 2+4)','general','u1','explicit','linear_algebra','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-017','university','math','medium','ดีเทอร์มิแนนต์ของเมทริกซ์ [[1,0],[0,1]] มีค่าเท่าใด?','["0","1","2","−1"]'::jsonb,1,'เมทริกซ์เอกลักษณ์มีดีเทอร์มิแนนต์เท่ากับ 1','general','u1','explicit','linear_algebra','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-018','university','math','hard','เวกเตอร์ศูนย์ในระนาบมีพิกัดใด?','["(1,1)","(0,1)","(1,0)","(0,0)"]'::jsonb,3,'เวกเตอร์ศูนย์มีองค์ประกอบทุกตัวเป็นศูนย์','general','u1','explicit','linear_algebra','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-019','secondary','science','easy','ออร์แกเนลล์ใดทำหน้าที่สร้างพลังงาน ATP ส่วนใหญ่ในเซลล์?','["นิวเคลียส","ไมโทคอนเดรีย","ไรโบโซม","ผนังเซลล์"]'::jsonb,1,'ไมโทคอนเดรียเป็นแหล่งสำคัญของการสร้าง ATP ในเซลล์','general','m2','explicit','biology','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-020','secondary','science','medium','พืชใช้แก๊สใดในการสังเคราะห์ด้วยแสง?','["ออกซิเจน","ไนโตรเจน","คาร์บอนไดออกไซด์","ไฮโดรเจน"]'::jsonb,2,'พืชใช้คาร์บอนไดออกไซด์และน้ำในการสังเคราะห์ด้วยแสง','general','m2','explicit','biology','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-021','secondary','science','hard','หน่วยพื้นฐานของสิ่งมีชีวิตคืออะไร?','["อวัยวะ","เนื้อเยื่อ","เซลล์","ระบบอวัยวะ"]'::jsonb,2,'เซลล์เป็นหน่วยโครงสร้างและหน้าที่พื้นฐานของสิ่งมีชีวิต','general','m2','explicit','biology','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-022','secondary','science','easy','สัญลักษณ์ทางเคมีของธาตุออกซิเจนคือข้อใด?','["Ox","O","Og","O₂"]'::jsonb,1,'สัญลักษณ์ธาตุออกซิเจนคือ O','general','m3','explicit','chemistry','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-023','secondary','science','medium','สารละลายที่มีค่า pH น้อยกว่า 7 จัดเป็นสารประเภทใด?','["กรด","เบส","กลาง","เกลือเท่านั้น"]'::jsonb,0,'ที่อุณหภูมิอ้างอิงทั่วไป pH ต่ำกว่า 7 เป็นกรด','general','m3','explicit','chemistry','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-024','secondary','science','hard','น้ำบริสุทธิ์มีสูตรเคมีใด?','["CO₂","NaCl","H₂O","O₂"]'::jsonb,2,'โมเลกุลน้ำประกอบด้วยไฮโดรเจน 2 อะตอมและออกซิเจน 1 อะตอม','general','m3','explicit','chemistry','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-025','secondary','science','easy','โลกมีรูปร่างใกล้เคียงกับรูปทรงใด?','["ทรงลูกบาศก์","ทรงกลมแป้น","ทรงกรวย","ทรงกระบอก"]'::jsonb,1,'โลกมีลักษณะเป็นทรงกลมแป้นเล็กน้อยบริเวณขั้ว','general','m1','explicit','earth_space','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-026','secondary','science','medium','การหมุนรอบตัวเองของโลกทำให้เกิดปรากฏการณ์ใด?','["ฤดูกาล","กลางวันและกลางคืน","น้ำขึ้นน้ำลงเท่านั้น","สุริยุปราคา"]'::jsonb,1,'ด้านที่หันเข้าหาดวงอาทิตย์เป็นกลางวัน อีกด้านเป็นกลางคืน','general','m1','explicit','earth_space','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-027','secondary','science','hard','ดาวเคราะห์ดวงใดอยู่ใกล้ดวงอาทิตย์ที่สุด?','["โลก","ดาวศุกร์","ดาวพุธ","ดาวอังคาร"]'::jsonb,2,'ดาวพุธเป็นดาวเคราะห์ลำดับแรกจากดวงอาทิตย์','general','m1','explicit','earth_space','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-028','primary','english','easy','Choose the opposite of “ancient”.','["old","modern","historic","early"]'::jsonb,1,'Modern is the opposite of ancient.','general','p5','explicit','vocabulary','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-029','primary','english','medium','What does “generous” mean?','["willing to give","always angry","very tired","afraid"]'::jsonb,0,'Generous describes someone willing to give or share.','general','p5','explicit','vocabulary','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-030','primary','english','hard','Choose the synonym of “begin”.','["finish","start","close","break"]'::jsonb,1,'Start has the same meaning as begin.','general','p5','explicit','vocabulary','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-031','secondary','english','easy','Choose the correct sentence.','["She go to school.","She goes to school.","She going school.","She gone to school."]'::jsonb,1,'With he/she/it in the simple present, the verb usually takes -s.','general','m2','explicit','grammar','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-032','secondary','english','medium','Choose the correct past form: “They ___ dinner yesterday.”','["eat","eats","ate","eating"]'::jsonb,2,'The past form of eat is ate.','general','m2','explicit','grammar','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-033','secondary','english','hard','Which word is a pronoun?','["quickly","beautiful","they","under"]'::jsonb,2,'They is a personal pronoun.','general','m2','explicit','grammar','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-034','secondary','english','easy','Read: “The shop closes at 8 p.m.” When does the shop close?','["6 p.m.","7 p.m.","8 p.m.","9 p.m."]'::jsonb,2,'The sentence states that it closes at 8 p.m.','general','m2','explicit','reading','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-035','secondary','english','medium','Read: “Nina took an umbrella because it was raining.” Why did Nina take an umbrella?','["It was raining.","It was sunny.","She lost her bag.","She was cold."]'::jsonb,0,'The reason is explicitly given: it was raining.','general','m2','explicit','reading','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-036','secondary','english','hard','Read: “Tom studies every evening to prepare for the test.” What is Tom preparing for?','["A trip","A test","A concert","A game"]'::jsonb,1,'The sentence says he studies to prepare for the test.','general','m2','explicit','reading','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-037','secondary','english','easy','Which is the most appropriate email greeting to a teacher?','["Hey!","Dear Ms. Lee,","Yo teacher,","What''s up?"]'::jsonb,1,'Dear plus the recipient''s name/title is a suitable formal greeting.','general','m4','explicit','writing','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-038','secondary','english','medium','Which sentence uses correct punctuation?','["Where are you going.","Where are you going?","Where are you going!","Where are you going,"]'::jsonb,1,'A direct question ends with a question mark.','general','m4','explicit','writing','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-039','secondary','english','hard','Which sentence is a clear topic sentence?','["For example, yesterday.","There are several benefits of regular exercise.","And then it happened.","Because of that."]'::jsonb,1,'A topic sentence introduces the main idea of a paragraph.','general','m4','explicit','writing','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-040','primary','thai','easy','คำใดเป็นคำนาม?','["วิ่ง","โรงเรียน","สวย","เร็ว"]'::jsonb,1,'โรงเรียนเป็นชื่อสถานที่ จึงเป็นคำนาม','general','p5','explicit','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-041','primary','thai','medium','คำว่า “และ” ทำหน้าที่เป็นคำชนิดใด?','["คำนาม","คำกริยา","คำสันธาน","คำวิเศษณ์"]'::jsonb,2,'และ ใช้เชื่อมคำหรือข้อความ','general','p5','explicit','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-042','primary','thai','hard','ข้อใดเป็นคำกริยา?','["โต๊ะ","ดอกไม้","กระโดด","สีแดง"]'::jsonb,2,'กระโดดแสดงอาการหรือการกระทำ','general','p5','explicit','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-043','secondary','thai','easy','อ่านข้อความ “ฝนตกหนักตลอดคืน ถนนบางสายจึงมีน้ำท่วม” เหตุใดถนนจึงมีน้ำท่วม?','["ฝนตกหนัก","อากาศร้อน","ลมสงบ","รถมีจำนวนมาก"]'::jsonb,0,'ข้อความระบุว่าฝนตกหนักตลอดคืนเป็นเหตุให้เกิดน้ำท่วม','general','m1','explicit','reading_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-044','secondary','thai','medium','ใจความสำคัญของย่อหน้าคืออะไร?','["รายละเอียดปลีกย่อย","ประเด็นหลักที่ผู้เขียนต้องการสื่อ","ชื่อผู้เขียน","จำนวนประโยค"]'::jsonb,1,'ใจความสำคัญคือสาระหลักของข้อความ','general','m1','explicit','reading_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-045','secondary','thai','hard','การอ่านจับใจความควรทำสิ่งใดเป็นอันดับสำคัญ?','["จำทุกคำ","ค้นหาประเด็นหลัก","อ่านเฉพาะประโยคสุดท้าย","นับจำนวนตัวอักษร"]'::jsonb,1,'การจับใจความมุ่งค้นหาประเด็นหลักและสาระสำคัญ','general','m1','explicit','reading_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-046','secondary','thai','easy','คำประพันธ์ประเภทกลอนสุภาพหนึ่งบทมีกี่วรรค?','["2","3","4","5"]'::jsonb,2,'กลอนสุภาพหนึ่งบทมี 4 วรรค','general','m4','explicit','literature','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-047','secondary','thai','medium','ข้อใดเป็นลักษณะของอุปมา?','["เปรียบเทียบโดยใช้คำเช่น เหมือน ดุจ ราวกับ","กล่าวเกินจริง","เลียนเสียงธรรมชาติ","กล่าวแทนสิ่งหนึ่งด้วยอีกสิ่งหนึ่งโดยไม่ใช้คำเปรียบ"]'::jsonb,0,'อุปมาเป็นการเปรียบเทียบโดยมีคำแสดงความเหมือน','general','m4','explicit','literature','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-048','secondary','thai','hard','การวิเคราะห์ตัวละครควรพิจารณาสิ่งใด?','["สีปกหนังสือ","คำพูด การกระทำ และแรงจูงใจ","จำนวนบท","ขนาดตัวอักษร"]'::jsonb,1,'ลักษณะตัวละครพิจารณาจากคำพูด การกระทำ และเหตุผลในการตัดสินใจ','general','m4','explicit','literature','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-049','secondary','social','easy','หลักฐานชั้นต้นทางประวัติศาสตร์คือข้อใด?','["บทสรุปในหนังสือเรียน","จดหมายที่เขียนในช่วงเกิดเหตุการณ์","บทความวิเคราะห์สมัยใหม่","นิยายอิงประวัติศาสตร์"]'::jsonb,1,'จดหมายร่วมสมัยเป็นหลักฐานที่เกิดขึ้นในช่วงเหตุการณ์','general','m3','explicit','history','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-050','secondary','social','medium','เส้นเวลา (timeline) ใช้เพื่อประโยชน์ใด?','["แสดงลำดับเหตุการณ์","วัดอุณหภูมิ","คำนวณพื้นที่","แสดงทิศทางลม"]'::jsonb,0,'เส้นเวลาช่วยเรียงเหตุการณ์ตามลำดับเวลา','general','m3','explicit','history','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-051','secondary','social','hard','การตรวจสอบความน่าเชื่อถือของหลักฐานควรทำอย่างไร?','["เชื่อทุกแหล่งทันที","พิจารณาผู้สร้าง จุดประสงค์ และบริบท","เลือกเฉพาะแหล่งที่เห็นด้วย","ดูเฉพาะความยาวเอกสาร"]'::jsonb,1,'การประเมินต้องดูที่มา จุดประสงค์ และบริบทของหลักฐาน','general','m3','explicit','history','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-052','secondary','social','easy','เส้นละติจูดใช้บอกตำแหน่งใด?','["เหนือหรือใต้ของเส้นศูนย์สูตร","ตะวันออกหรือตะวันตกของกรีนิช","ความสูงจากระดับน้ำทะเล","ความลึกของมหาสมุทร"]'::jsonb,0,'ละติจูดวัดตำแหน่งเหนือหรือใต้ของเส้นศูนย์สูตร','general','m2','explicit','geography','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-053','secondary','social','medium','เครื่องมือใดใช้วัดแผ่นดินไหว?','["บารอมิเตอร์","ไซสโมกราฟ","เทอร์มอมิเตอร์","ไฮโกรมิเตอร์"]'::jsonb,1,'ไซสโมกราฟใช้บันทึกคลื่นไหวสะเทือน','general','m2','explicit','geography','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-054','secondary','social','hard','มาตราส่วนแผนที่ใช้บอกอะไร?','["ความสัมพันธ์ระหว่างระยะบนแผนที่กับระยะจริง","จำนวนประชากร","อุณหภูมิรายวัน","ชนิดของดินเท่านั้น"]'::jsonb,0,'มาตราส่วนแสดงอัตราส่วนระยะทางบนแผนที่ต่อระยะจริง','general','m2','explicit','geography','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-055','secondary','social','easy','หน้าที่สำคัญของรัฐธรรมนูญคือข้อใด?','["กำหนดโครงสร้างและหลักการใช้อำนาจรัฐ","กำหนดราคาสินค้าทุกชนิด","ใช้แทนกฎหมายทุกฉบับ","กำหนดคะแนนสอบ"]'::jsonb,0,'รัฐธรรมนูญเป็นกฎหมายสูงสุดที่กำหนดโครงสร้างและกรอบอำนาจรัฐ','general','m3','explicit','civics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-056','secondary','social','medium','การเคารพสิทธิของผู้อื่นหมายถึงข้อใด?','["แสดงความคิดเห็นโดยไม่คุกคามผู้อื่น","บังคับให้ทุกคนเห็นเหมือนกัน","เผยแพร่ข้อมูลส่วนตัวผู้อื่น","ขัดขวางการใช้สิทธิ"]'::jsonb,0,'การใช้สิทธิต้องคำนึงถึงสิทธิและเสรีภาพของผู้อื่น','general','m3','explicit','civics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-057','secondary','social','hard','ข้อใดเป็นตัวอย่างของการมีส่วนร่วมในชุมชน?','["ร่วมประชุมรับฟังและเสนอความคิดเห็น","เพิกเฉยต่อปัญหาส่วนรวม","ทำลายทรัพย์สินสาธารณะ","เผยแพร่ข่าวที่ไม่ตรวจสอบ"]'::jsonb,0,'การประชุมและเสนอความคิดเห็นเป็นการมีส่วนร่วมอย่างสร้างสรรค์','general','m3','explicit','civics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-058','secondary','social','easy','เมื่อราคาสินค้าสูงขึ้น โดยปัจจัยอื่นคงที่ ปริมาณความต้องการซื้อโดยทั่วไปเป็นอย่างไร?','["เพิ่มขึ้น","ลดลง","คงเดิมเสมอ","ไม่มีความสัมพันธ์"]'::jsonb,1,'ตามกฎอุปสงค์ ราคาสูงขึ้นมักทำให้ปริมาณซื้อที่ต้องการลดลง','general','m2','explicit','economics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-059','secondary','social','medium','ต้นทุนค่าเสียโอกาสหมายถึงอะไร?','["มูลค่าของทางเลือกที่ดีที่สุดที่สละไป","ค่าใช้จ่ายทั้งหมดของร้านค้า","กำไรสุทธิเท่านั้น","ราคาสินค้าต่ำสุด"]'::jsonb,0,'ค่าเสียโอกาสคือคุณค่าของทางเลือกที่ดีที่สุดที่ไม่ได้เลือก','general','m2','explicit','economics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-060','secondary','social','hard','เงินเฟ้อหมายถึงข้อใด?','["ระดับราคาสินค้าและบริการโดยทั่วไปเพิ่มขึ้นต่อเนื่อง","ราคาสินค้าทุกชนิดลดลง","รายได้ทุกคนเพิ่มเท่ากัน","ปริมาณเงินหายไปทั้งหมด"]'::jsonb,0,'เงินเฟ้อคือการเพิ่มขึ้นของระดับราคาทั่วไปอย่างต่อเนื่อง','general','m2','explicit','economics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-061','primary','iq','easy','ลำดับ 3, 6, 9, 12, ... จำนวนถัดไปคือเท่าใด?','["13","14","15","16"]'::jsonb,2,'ลำดับเพิ่มขึ้นครั้งละ 3','general','p5','explicit','patterns','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-062','primary','iq','medium','ลำดับ 1, 2, 4, 8, ... จำนวนถัดไปคือเท่าใด?','["10","12","14","16"]'::jsonb,3,'แต่ละพจน์คูณ 2','general','p5','explicit','patterns','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-063','primary','iq','hard','รูปแบบ A, C, E, G, ... ตัวอักษรถัดไปคือข้อใด?','["H","I","J","K"]'::jsonb,1,'ข้ามตัวอักษรครั้งละหนึ่งตัว: A, C, E, G, I','general','p5','explicit','patterns','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-064','secondary','iq','easy','ทุกแมวเป็นสัตว์ และมะลิเป็นแมว ข้อสรุปใดถูกต้อง?','["มะลิเป็นสัตว์","สัตว์ทุกตัวเป็นแมว","มะลิเป็นสุนัข","ไม่มีข้อสรุป"]'::jsonb,0,'เมื่อแมวทุกตัวเป็นสัตว์และมะลิเป็นแมว จึงสรุปได้ว่ามะลิเป็นสัตว์','general','m2','explicit','logic','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-065','secondary','iq','medium','ถ้าฝนตก ถนนเปียก วันนี้ถนนไม่เปียก ตามเงื่อนไขนี้สรุปได้อย่างไร?','["ฝนตกแน่นอน","ฝนไม่ตก","ถนนเปียก","สรุปไม่ได้เลย"]'::jsonb,1,'ใช้รูปแบบตรรกะปฏิเสธผล: เมื่อผลไม่เกิด เหตุที่กำหนดไว้ย่อมไม่เกิดในเงื่อนไขนี้','general','m2','explicit','logic','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-066','secondary','iq','hard','ข้อใดเป็นข้อสรุปที่สมเหตุสมผลจาก “นักเรียนทุกคนในห้องส่งงานแล้ว”?','["มีนักเรียนบางคนไม่ส่งงาน","นักเรียนทุกคนในห้องส่งงานแล้ว","ไม่มีนักเรียนในห้อง","ครูส่งงานแล้ว"]'::jsonb,1,'เป็นการกล่าวซ้ำตามข้อมูลที่กำหนด','general','m2','explicit','logic','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-067','primary','iq','easy','ลูกบาศก์มีหน้าทั้งหมดกี่หน้า?','["4","5","6","8"]'::jsonb,2,'ลูกบาศก์มี 6 หน้า','general','p6','explicit','spatial','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-068','primary','iq','medium','เมื่อมองสี่เหลี่ยมจัตุรัสจากด้านบนโดยตรง จะเห็นเป็นรูปใด?','["วงกลม","สามเหลี่ยม","สี่เหลี่ยมจัตุรัส","ห้าเหลี่ยม"]'::jsonb,2,'มองตั้งฉากจากด้านบนยังเห็นรูปสี่เหลี่ยมจัตุรัส','general','p6','explicit','spatial','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved'),
('sol-bank-022-069','primary','iq','hard','รูปทรงใดมีฐานเป็นวงกลมหนึ่งฐานและมียอดแหลมหนึ่งยอด?','["ทรงกระบอก","ทรงกรวย","ทรงกลม","ลูกบาศก์"]'::jsonb,1,'ทรงกรวยมีฐานวงกลมและยอดแหลม','general','p6','explicit','spatial','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกทักษะ ไม่ใช่ข้อสอบทางการ','approved')
on conflict (id) do update set
 level=excluded.level,subject=excluded.subject,difficulty=excluded.difficulty,q=excluded.q,
 opts=excluded.opts,answer=excluded.answer,why=excluded.why,exam_track=excluded.exam_track,
 grade=excluded.grade,grade_assignment=excluded.grade_assignment,topic=excluded.topic,
 exam_source=excluded.exam_source,source_type=excluded.source_type,source_url=excluded.source_url,
 source_year=excluded.source_year,source_note=excluded.source_note,review_status=excluded.review_status,
 updated_at=now();
commit;

-- Verify coverage and answer-index integrity.
select subject,topic,level,difficulty,count(*) as total,
       count(*) filter (where review_status='approved') as approved,
       count(*) filter (where answer < 0 or answer >= jsonb_array_length(opts)) as invalid_answers
from public.questions
where id like 'sol-bank-022-%'
group by subject,topic,level,difficulty
order by subject,topic,level,difficulty;
