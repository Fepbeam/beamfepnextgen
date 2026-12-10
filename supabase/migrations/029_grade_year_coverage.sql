-- Migration 029: fill grade/year coverage for each subject bank.
-- Existing questions moved here retain their subject/topic and receive estimated grade placement.
begin;

-- Replace repeated stems from earlier seed sets with distinct learning targets.
update public.questions
set q='ลูกบาศก์ยาวด้านละ 2 เซนติเมตร มีปริมาตรเท่าใด?',
    opts='["4 ลบ.ซม.","6 ลบ.ซม.","8 ลบ.ซม.","10 ลบ.ซม."]'::jsonb,
    answer=2,
    why='ปริมาตรลูกบาศก์ = ด้าน × ด้าน × ด้าน = 2 × 2 × 2 = 8 ลูกบาศก์เซนติเมตร',
    updated_at=now()
where id='sol-bank-022-067';

update public.questions
set q='Which sentence correctly uses “fewer” with a countable plural noun?',
    updated_at=now()
where id='sol-bank-025-037';

update public.questions
set q='เมื่อพบข้อความที่เปิดเผยหมายเลขโทรศัพท์ของผู้อื่นโดยไม่ได้รับอนุญาต ควรทำอย่างไร?',
    opts='["ไม่ส่งต่อและแจ้งผู้ดูแลให้ช่วยจัดการ","คัดลอกไปเผยแพร่ต่อ","นำไปใช้สมัครบริการโดยไม่บอกเจ้าของ","บันทึกไว้เพื่อส่งให้คนอื่น"]'::jsonb,
    answer=0,
    why='การไม่ส่งต่อช่วยลดการละเมิดความเป็นส่วนตัว และควรแจ้งผู้ดูแลเพื่อดำเนินการแก้ไข',
    updated_at=now()
where id='sol-bank-027-046';

update public.questions
set q='หากราคาขายต่ำกว่าราคาดุลยภาพในตลาดแข่งขัน โดยปัจจัยอื่นคงเดิม มีแนวโน้มเกิดสถานการณ์ใด?',
    opts='["สินค้าขาดตลาด เพราะปริมาณต้องการซื้อมากกว่าปริมาณเสนอขาย","สินค้าเหลือเกิน เพราะผู้ขายเสนอขายมากกว่าผู้ซื้อ","ตลาดอยู่ดุลยภาพพอดี","ไม่มีผู้บริโภคต้องการซื้อสินค้า"]'::jsonb,
    answer=0,
    why='เมื่อราคาต่ำกว่าดุลยภาพ ปริมาณอุปสงค์จะมากกว่าปริมาณอุปทาน จึงเกิดสินค้าขาดตลาด',
    updated_at=now()
where id='sol-bank-027-064';

update public.questions
set q='ตลาดอยู่ในภาวะดุลยภาพเมื่อใด?',
    opts='["ปริมาณเสนอขายเท่ากับปริมาณต้องการซื้อ","ผู้ขายกำหนดราคาได้ฝ่ายเดียว","ปริมาณเสนอขายเป็นศูนย์","ผู้ซื้อทุกคนซื้อสินค้าได้ไม่จำกัด"]'::jsonb,
    answer=0,
    why='ราคาดุลยภาพคือระดับราคาที่ปริมาณอุปสงค์เท่ากับปริมาณอุปทาน',
    updated_at=now()
where id='sol-bank-027-065';

update public.questions
set q='GDP ที่แท้จริงแตกต่างจาก GDP ที่เป็นตัวเงินอย่างไร?',
    opts='["ปรับผลของการเปลี่ยนแปลงระดับราคาเพื่อเปรียบเทียบปริมาณผลผลิต","รวมเฉพาะสินค้านำเข้า","นับเฉพาะรายได้จากภาษี","ไม่รวมบริการขั้นสุดท้าย"]'::jsonb,
    answer=0,
    why='GDP ที่แท้จริงใช้ราคาคงที่หรือปรับผลของระดับราคาเพื่อแยกการเปลี่ยนแปลงด้านปริมาณผลผลิต',
    updated_at=now()
where id='sol-bank-027-066';

-- Grade/year labels for the authored 023–029 practice bank are estimates,
-- not claims of alignment with a specific institution's curriculum.
update public.questions
set grade_assignment='difficulty_estimate',
    updated_at=now()
where id like 'sol-bank-023-%'
   or id like 'sol-bank-024-%'
   or id like 'sol-bank-025-%'
   or id like 'sol-bank-026-%'
   or id like 'sol-bank-027-%'
   or id like 'sol-bank-028-%'
   or id like 'sol-bank-029-%';


update public.questions as q
set grade = v.grade,
    level = v.level,
    grade_assignment = 'difficulty_estimate',
    updated_at = now()
from (values
('sol-bank-023-math-076','u5','university'),
('sol-bank-023-math-077','u6','university'),
('sol-bank-024-005','p1','primary'),
('sol-bank-024-006','p2','primary'),
('sol-bank-024-009','p3','primary'),
('sol-bank-024-010','p6','primary'),
('sol-bank-024-012','u1','university'),
('sol-bank-024-015','u2','university'),
('sol-bank-024-018','u3','university'),
('sol-bank-024-022','u4','university'),
('sol-bank-024-025','u5','university'),
('sol-bank-024-028','u6','university'),
('sol-bank-025-030','m1','secondary'),
('sol-bank-025-022','m5','secondary'),
('sol-bank-025-042','m6','secondary'),
('sol-bank-025-065','u1','university'),
('sol-bank-025-066','u2','university'),
('sol-bank-025-067','u3','university'),
('sol-bank-025-068','u4','university'),
('sol-bank-025-069','u5','university'),
('sol-bank-025-070','u6','university'),
('sol-bank-026-061','m3','secondary'),
('sol-bank-026-063','m5','secondary'),
('sol-bank-026-065','m6','secondary'),
('sol-bank-026-083','u1','university'),
('sol-bank-026-084','u2','university'),
('sol-bank-026-085','u3','university'),
('sol-bank-026-086','u4','university'),
('sol-bank-026-087','u5','university'),
('sol-bank-026-088','u6','university'),
('sol-bank-027-043','m1','secondary'),
('sol-bank-027-047','m4','secondary'),
('sol-bank-027-050','m5','secondary'),
('sol-bank-027-051','m6','secondary'),
('sol-bank-027-014','u1','university'),
('sol-bank-027-020','u2','university'),
('sol-bank-027-042','u3','university'),
('sol-bank-027-054','u4','university'),
('sol-bank-027-077','u5','university'),
('sol-bank-027-083','u6','university'),
('sol-bank-028-033','m1','secondary'),
('sol-bank-028-037','m3','secondary'),
('sol-bank-028-041','m4','secondary'),
('sol-bank-028-045','m5','secondary'),
('sol-bank-028-049','m6','secondary'),
('sol-bank-028-055','u1','university'),
('sol-bank-028-056','u2','university'),
('sol-bank-028-057','u3','university'),
('sol-bank-028-058','u4','university'),
('sol-bank-028-059','u5','university'),
('sol-bank-028-060','u6','university')
) as v(id,grade,level)
where q.id = v.id;

insert into public.questions
(id,level,subject,difficulty,q,opts,answer,why,exam_track,grade,grade_assignment,topic,exam_source,source_type,source_url,source_year,source_note,review_status)
values
('sol-bank-029-eng-001','primary','english','easy','Choose the English word for “แมว”.','["cat","dog","pen","sun"]'::jsonb,0,'Cat is the English word for แมว.','general','p1','difficulty_estimate','vocabulary','Solomon original practice','generated_practice',null,null,'Original beginner English practice question.','approved'),
('sol-bank-029-eng-002','primary','english','easy','Complete the sentence: “I ___ a student.”','["am","is","are","be"]'::jsonb,0,'The subject I takes the verb am in the present tense.','general','p2','difficulty_estimate','grammar','Solomon original practice','generated_practice',null,null,'Original beginner English practice question.','approved'),
('sol-bank-029-eng-003','primary','english','easy','Choose the word that means “big”.','["large","small","short","slow"]'::jsonb,0,'Large means big in size.','general','p3','difficulty_estimate','vocabulary','Solomon original practice','generated_practice',null,null,'Original beginner English practice question.','approved'),
('sol-bank-029-eng-004','primary','english','easy','Complete the sentence: “They ___ happy.”','["are","is","am","be"]'::jsonb,0,'The plural subject They takes are.','general','p4','difficulty_estimate','grammar','Solomon original practice','generated_practice',null,null,'Original beginner English practice question.','approved'),
('sol-bank-029-thai-001','primary','thai','easy','คำใดเป็นคำนามที่เป็นชื่อสัตว์?','["แมว","วิ่ง","สวย","เร็ว"]'::jsonb,0,'แมวเป็นชื่อสัตว์ จึงเป็นคำนาม.','general','p1','difficulty_estimate','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกภาษาไทยระดับประถม','approved'),
('sol-bank-029-thai-002','primary','thai','easy','คำใดเป็นคำกริยาในประโยค “น้องกินข้าว”?','["กิน","น้อง","ข้าว","อร่อย"]'::jsonb,0,'กินแสดงการกระทำของประธาน จึงเป็นคำกริยา.','general','p2','difficulty_estimate','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกภาษาไทยระดับประถม','approved'),
('sol-bank-029-thai-003','primary','thai','easy','คำใดมีความหมายตรงข้ามกับคำว่า “ร้อน”?','["เย็น","อุ่น","เดือด","อบอ้าว"]'::jsonb,0,'เย็นเป็นคำที่มีความหมายตรงข้ามกับร้อน.','general','p3','difficulty_estimate','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกภาษาไทยระดับประถม','approved'),
('sol-bank-029-thai-004','primary','thai','easy','ในประโยค “ดอกไม้สวยมาก” คำว่า “มาก” ทำหน้าที่ใด?','["ขยายคำว่า “สวย”","เป็นประธาน","เป็นกรรม","เป็นคำเชื่อม"]'::jsonb,0,'มากบอกระดับของความสวย จึงขยายคำว่า สวย.','general','p6','difficulty_estimate','grammar_th','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกภาษาไทยระดับประถม','approved'),
('sol-bank-029-social-001','primary','social','easy','บนแผนที่ทั่วไป ทิศเหนือมักอยู่ด้านใด?','["ด้านบน","ด้านล่าง","ด้านซ้าย","ด้านขวา"]'::jsonb,0,'แผนที่ทั่วไปมักกำหนดให้ทิศเหนืออยู่ด้านบน เว้นแต่จะระบุสัญลักษณ์ทิศทางเป็นอย่างอื่น.','general','p1','difficulty_estimate','geography','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกสังคมศึกษาระดับประถม','approved'),
('sol-bank-029-social-002','primary','social','easy','สัญลักษณ์บนแผนที่มีประโยชน์อย่างไร?','["ช่วยบอกความหมายของสิ่งที่แสดง","บอกอายุของผู้วาด","บอกวันเกิดของผู้ใช้แผนที่","กำหนดราคาของพื้นที่"]'::jsonb,0,'สัญลักษณ์ช่วยแทนสถานที่หรือสิ่งต่าง ๆ ให้ผู้อ่านเข้าใจข้อมูลบนแผนที่.','general','p2','difficulty_estimate','geography','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกสังคมศึกษาระดับประถม','approved'),
('sol-bank-029-social-003','primary','social','easy','แม่น้ำมีประโยชน์ต่อชุมชนในข้อใด?','["เป็นแหล่งน้ำสำหรับการดำรงชีวิตและเกษตรกรรม","ทำให้ไม่ต้องใช้แหล่งอาหาร","ทำให้ไม่มีฝนตก","ใช้แทนถนนได้ทุกกรณี"]'::jsonb,0,'แม่น้ำเป็นแหล่งน้ำที่ใช้ในชีวิตประจำวันและกิจกรรมเกษตรกรรม.','general','p3','difficulty_estimate','geography','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกสังคมศึกษาระดับประถม','approved'),
('sol-bank-029-social-004','primary','social','easy','การทิ้งขยะลงถังให้ถูกประเภทช่วยเรื่องใด?','["รักษาความสะอาดและช่วยคัดแยกขยะ","เพิ่มขยะลงแหล่งน้ำ","ทำให้ไม่ต้องเก็บขยะ","ทำให้ขยะทุกชนิดนำกลับมาใช้ได้ทันที"]'::jsonb,0,'การทิ้งขยะให้ถูกถังช่วยจัดการขยะและรักษาความสะอาดของชุมชน.','general','p4','difficulty_estimate','civics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกสังคมศึกษาระดับประถม','approved'),
('sol-bank-029-social-005','primary','social','easy','ข้อใดเป็นหน้าที่ของสมาชิกชุมชนที่ดี?','["เคารพกติกาและช่วยดูแลพื้นที่ส่วนรวม","ทำลายทรัพย์สินสาธารณะ","ทิ้งขยะในทางเดิน","กีดขวางการใช้พื้นที่ของผู้อื่น"]'::jsonb,0,'การเคารพกติกาและดูแลพื้นที่ส่วนรวมช่วยให้ชุมชนอยู่ร่วมกันได้ดี.','general','p5','difficulty_estimate','civics','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกสังคมศึกษาระดับประถม','approved'),
('sol-bank-029-iq-001','primary','iq','easy','ลำดับ 1, 2, 3, 4, … จำนวนถัดไปคือเท่าใด?','["5","6","7","8"]'::jsonb,0,'ลำดับเพิ่มขึ้นครั้งละ 1.','general','p1','difficulty_estimate','patterns','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกเชาวน์ปัญญาระดับประถม','approved'),
('sol-bank-029-iq-002','primary','iq','easy','ลำดับ 2, 4, 6, 8, … จำนวนถัดไปคือเท่าใด?','["10","9","11","12"]'::jsonb,0,'ลำดับเพิ่มขึ้นครั้งละ 2.','general','p2','difficulty_estimate','patterns','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกเชาวน์ปัญญาระดับประถม','approved'),
('sol-bank-029-iq-003','primary','iq','easy','ลำดับ 5, 10, 15, 20, … จำนวนถัดไปคือเท่าใด?','["25","22","24","30"]'::jsonb,0,'ลำดับเพิ่มขึ้นครั้งละ 5.','general','p3','difficulty_estimate','patterns','Solomon original practice','generated_practice',null,null,'สร้างใหม่เพื่อฝึกเชาวน์ปัญญาระดับประถม','approved')
on conflict (id) do nothing;

commit;

-- Verify that each subject has approved general-practice questions across all 18 grade/year filters.
select subject,
       count(*) filter (where review_status='approved' and exam_track='general') as approved_general_questions,
       count(distinct grade) filter (where review_status='approved' and exam_track='general') as grade_years_covered,
       array_agg(distinct grade order by grade) filter (where review_status='approved' and exam_track='general') as available_grades
from public.questions
where subject in ('math','science','english','thai','social','iq')
group by subject
order by subject;
