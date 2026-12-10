# Solomon โซโลมอน v5.1.0 — Supabase Free + GitHub Pages

ระบบเวอร์ชันนี้ใช้ Supabase เป็นฐานข้อมูลกลางและระบบบัญชี ไม่จำเป็นต้องซื้อ Render หรือใช้ Persistent Disk

## สถาปัตยกรรม

- GitHub Pages: ให้บริการหน้าเว็บจาก repository นี้
- Supabase Auth: สมัครสมาชิกและเข้าสู่ระบบด้วยอีเมล/รหัสผ่าน
- Supabase PostgreSQL: เก็บโปรไฟล์ คะแนนสะสม ประวัติการเล่น และคลังคำถามร่วมกันทุกบัญชี
- Supabase Edge Function `solomon-api`: ตรวจ access token, จัดการรอบเกม และคำนวณ/บันทึกดาวบนฝั่งเซิร์ฟเวอร์
- Leaderboard: เรียก SQL RPC ฝั่งฐานข้อมูล และหน้าเว็บดึงอันดับซ้ำทุก 15 วินาที (near-real-time polling ไม่ใช่ push แบบทันที)

## ตั้งค่า Supabase (Free)

1. เปิด Supabase Dashboard ของโปรเจกต์
2. เข้า SQL Editor แล้วรันไฟล์ใน `supabase/migrations/` ตามลำดับหมายเลข ตั้งแต่ 001 ถึง 029 (ห้ามข้าม migration ที่ยังไม่เคยรัน)
   - หากติดตั้งระบบเดิมถึง 018 แล้ว ให้รันเฉพาะ 019 ถึง 029
   - หรือใช้ไฟล์รวม `supabase/SQL_EDITOR_EXAM_BANK_ALL.sql` สำหรับ migrations 016–029 ตามลำดับเท่านั้น
3. ไปที่ Authentication → Sign In / Providers → Email แล้วเปิด Email provider
4. ตั้ง Site URL เป็น `https://fepbeam.github.io` และเพิ่ม Redirect URL `https://fepbeam.github.io/beamfepnextgen/**`
5. หากต้องการให้สมัครแล้วเข้าใช้ได้ทันที ให้ปิด Confirm email; หากเปิดไว้ ผู้สมัครต้องยืนยันอีเมลก่อนเข้าสู่ระบบ
6. Edge Function ใช้ secrets ที่ Supabase จัดเตรียมให้: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` โดย service role key ต้องอยู่ใน Supabase เท่านั้น ห้ามใส่ใน GitHub หรือไฟล์หน้าเว็บ

## Deploy Edge Function โดยไม่ใช้ Terminal

ตั้งค่าครั้งเดียว:
1. ใน Supabase Dashboard → Account → Access Tokens สร้าง Access Token แล้วคัดลอกเก็บเป็นความลับ
2. เปิด GitHub repository → Settings → Secrets and variables → Actions
3. กด New repository secret แล้วสร้าง:
   - `SUPABASE_ACCESS_TOKEN` = Access Token ที่สร้างจาก Supabase
   - `SUPABASE_PROJECT_ID` = `obvvlfdlaaatphqjvsie`
4. ห้ามใส่ Access Token ในไฟล์โค้ดหรือส่งให้ผู้อื่น

หลังจากรวม workflow นี้เข้า `main`:
- GitHub Actions จะ Deploy `solomon-api` อัตโนมัติเมื่อมีการแก้ Edge Function หรือ `supabase/config.toml`
- หากต้องการ Deploy เอง เปิด GitHub → Actions → Deploy Solomon Supabase Edge Function → Run workflow
- Workflow ใช้การตั้งค่า `verify_jwt = false` ใน `supabase/config.toml` เฉพาะฟังก์ชันนี้; ตัวฟังก์ชันตรวจ access token ด้วย `auth.getUser()` เอง

ทางเลือก: ผู้ที่ติดตั้ง Supabase CLI แล้วสามารถ deploy ด้วยคำสั่ง `supabase functions deploy solomon-api --project-ref obvvlfdlaaatphqjvsie`

## เผยแพร่หน้าเว็บบน GitHub Pages

1. เปิด repository → Settings → Pages
2. เลือก Deploy from a branch
3. เลือก branch `main` และ folder `/(root)` แล้วกด Save
4. เปิด `https://fepbeam.github.io/beamfepnextgen/`
5. ตรวจว่า `config.js` มี Project URL และ Publishable Key ที่ถูกต้อง (Publishable Key ใช้บน browser ได้; ห้ามใช้ Secret key หรือ service_role key)

## Render (ทางเลือก ไม่จำเป็นสำหรับระบบ Supabase)

ถ้าต้องการทดลองโฮสต์หน้าเว็บบน Render เพิ่มเติม ให้สร้าง Web Service จาก repository นี้และเลือก Free plan ได้ ไฟล์ `render.yaml` ใช้ Node 22 และไม่มี Persistent Disk เพื่อไม่ให้เกิดค่าใช้จ่ายจาก disk

ข้อจำกัด: Render Free อาจ sleep เมื่อไม่มีการใช้งาน และไฟล์ในเครื่องอาจหายเมื่อ service ถูกสร้างใหม่ ดังนั้นอย่าใช้ SQLite ใน Render เป็นฐานข้อมูลสมาชิกหรือคะแนน ข้อมูลจริงของระบบนี้ต้องอยู่ใน Supabase เท่านั้น

## ระบบที่มีในโค้ด

- สมัคร/เข้าสู่ระบบผ่าน Supabase Auth
- ทุกบัญชีใช้ PostgreSQL ชุดเดียวกัน
- เกมสุ่มคำถามและตรวจคำตอบผ่าน Edge Function
- คะแนนดาวคำนวณและบันทึกฝั่งเซิร์ฟเวอร์
- Leaderboard รายสัปดาห์และตลอดกาลผ่าน SQL RPC
- หน้าเว็บรีเฟรชอันดับทุก 15 วินาที
- ข้อมูลบันทึกส่วนตัว/อารมณ์เดิมยังอยู่ในเครื่องผู้ใช้

## ทดสอบ

```bash
npm test
```

ชุดทดสอบปัจจุบันเป็น frontend/static checks ยังไม่ใช่การทดสอบ end-to-end กับ Supabase ที่ deploy แล้ว ต้องทดสอบสมัคร/ล็อกอิน เล่นเกม และดูอันดับด้วยบัญชีจริงอย่างน้อยสองบัญชีหลังรัน migrations และ deploy Edge Function

## ความปลอดภัย

- ห้าม commit `.env`, database password, access token หรือ service role key
- Publishable key เป็นคีย์สำหรับ client และไม่ใช่ service role key
- ตารางคะแนนไม่มี policy ให้ client เขียนคะแนนโดยตรง
- อย่าเชื่อถือคะแนนที่คำนวณจาก browser; Edge Function เป็นผู้ตรวจและบันทึกคะแนน


## คลังข้อสอบ: เลือกวิชา/ระดับชั้น/ความยาก

- หากฐานข้อมูลรันถึง 015 แล้ว ให้ใช้ไฟล์ `supabase/SQL_EDITOR_EXAM_BANK_ALL.sql` ซึ่งรวม migrations 016–029 ตามลำดับ
- หากฐานข้อมูลรันถึง 018 แล้ว ให้รัน migrations 019–029 หรือหากฐานข้อมูลรันถึง 022 แล้ว ให้รัน migrations 023–029; หากรันถึง 028 แล้ว ให้รันเฉพาะ Migration 029
- ห้ามรัน migration ที่ติดตั้งไปแล้วซ้ำ หากมีการแก้ไขข้อมูลคำถาม seed ด้วยตนเอง
- ผู้เรียนเลือกเฉพาะวิชา ระดับชั้น/ปี ระดับความยาก และสนามสอบ ระบบรวมคำถามทุกหัวข้อภายในวิชาที่เลือกให้อัตโนมัติ
- ข้อมูล `topic` ยังคงเก็บภายในฐานข้อมูลเพื่อช่วยจัดการคุณภาพและวิเคราะห์คลังข้อสอบ แต่ไม่มีตัวเลือกหรือการกรองหัวข้อย่อยในหน้าผู้เรียน
- Migration 021 เพิ่มโจทย์ฟิสิกส์ฝึกใหม่ 50 ข้อ, Migration 022 เพิ่มโจทย์ฝึก 69 ข้อ และ Migrations 023–028 เพิ่มข้อสอบใหม่ 458 ข้อ และ Migration 029 เพิ่มอีก 16 ข้อ พร้อมกระจายระดับชั้นให้ครบ เพื่อให้ข้อสอบที่ผ่านอนุมัติมีอย่างน้อย 100 ข้อต่อวิชาหลัก ได้แก่ คณิตศาสตร์ วิทยาศาสตร์ ภาษาอังกฤษ ภาษาไทย สังคมศึกษา และเชาวน์ปัญญา โดยครอบคลุมเนื้อหาหลากหลายด้านภายในแต่ละวิชา
- เมื่อรัน migrations ถึง 029 แล้ว จะมีข้อสอบสถานะ `approved` อย่างน้อย 100 ข้อต่อวิชาหลักในสนามฝึกทั่วไป โดยตัวเลขนี้นับเฉพาะข้อที่ API ใช้สร้างข้อสอบได้ ไม่รวมรายการที่ยังรอตรวจทาน
- แต่ละวิชามีข้อสอบกระจายให้เลือกครบ ป.1–ป.6, ม.1–ม.6 และมหาวิทยาลัยปี 1–6 โดย `grade_assignment='difficulty_estimate'` หมายถึงระดับชั้นเป็นการประมาณเพื่อจัดชุดฝึก ไม่ใช่การรับรองว่าเป็นข้อสอบตามหลักสูตรเฉพาะของทุกสถาบัน
- ข้อสอบที่สร้างใหม่ระบุเป็น `generated_practice` ไม่ได้อ้างว่าเป็นข้อสอบจริง ส่วนข้อมูลเก่าที่ไม่แน่ใจจะอยู่ในหมวด “อื่น ๆ / รอตรวจทาน” แทนการเดาหมวด
