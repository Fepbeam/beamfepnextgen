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
2. เข้า SQL Editor แล้วรันไฟล์ตามลำดับ:
   - `supabase/migrations/001_solomon_schema.sql`
   - `supabase/migrations/002_seed_questions.sql`
   - `supabase/migrations/003_game_rounds.sql`
   - `supabase/migrations/004_leaderboard_rpc.sql`
   - `supabase/migrations/005_daily_gamification.sql`
   - `supabase/migrations/014_exam_question_bank.sql`
   - `supabase/migrations/015_exam_question_bank_seed.sql`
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


## คลังข้อสอบ: หมวดวิชา/หัวข้อย่อย/ระดับชั้น

- รัน `014_exam_question_bank.sql` ก่อน แล้วรัน `015_exam_question_bank_seed.sql` ใน SQL Editor
- มีไฟล์รวมสำหรับ SQL Editor ที่ `supabase/SQL_EDITOR_EXAM_BANK_ALL.sql` (รวมเฉพาะ Migrations 019–021 (exam question bank, curated seeds, and 50-question Physics set)needs_review` เพื่อไม่เดาหมวดให้ผิด
- ข้อสอบที่เพิ่มใน migration 015 เป็นโจทย์ฝึกที่เขียนขึ้นใหม่ ไม่ได้อ้างว่าเป็นข้อสอบจริงหรือคัดลอกข้อสอบเก่า หากเพิ่มข้อสอบจากแหล่งจริง ต้องใส่ URL/ปี/หมายเหตุแหล่งที่มา ตรวจเฉลย และผ่านการตรวจทานก่อนตั้ง `source_type='official_verified'` และ `review_status='approved'`.


### Exam bank topic accuracy and Physics expansion

- Apply migrations 019, 020, and 021 after migrations 001–018.
- The quiz and mock-exam API now rechecks subject, topic, level, grade, difficulty, and exam track against every returned row; selecting Science → Physics cannot include Biology, Chemistry, or Earth & Space.
- Migration 021 adds 50 original Physics practice questions for the general practice track, across mechanics, energy, waves, optics, electricity, magnetism, and heat.
- Ambiguous legacy rows are moved to the “other / needs review” bucket rather than being guessed into Physics.
- All generated practice questions are labeled as generated practice, not official past-paper questions.
