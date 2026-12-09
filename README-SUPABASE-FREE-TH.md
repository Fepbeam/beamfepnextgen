# Solomon v5.0 — Supabase Free (0 บาท)

รุ่นนี้ย้ายบัญชี คะแนน และ API ไป Supabase Free โดยหน้าเว็บยังเผยแพร่บน GitHub Pages ได้ ไม่ต้องใช้ Render

## 1) สร้าง Supabase Project
1. เปิด https://supabase.com/dashboard แล้วสร้าง Organization/Project เลือก Free
2. เลือก Region ที่ใกล้ผู้ใช้ เช่น Singapore
3. Project Settings → API: คัดลอก Project URL และ Publishable key (ขึ้นต้น sb_publishable_)
4. ห้ามนำ Secret key หรือ service_role key ใส่ในหน้าเว็บหรือ commit ลง GitHub

## 2) สร้างตารางและนำเข้าคลังข้อสอบ
เปิด SQL Editor แล้วรันตามลำดับ:
- supabase/migrations/001_solomon_schema.sql
- supabase/migrations/002_seed_questions.sql
- supabase/migrations/003_game_rounds.sql
- supabase/migrations/004_leaderboard_rpc.sql

## 3) ตั้งค่า Auth
Authentication → Providers → Email เปิดใช้งาน Email.
เพื่อให้สมัครแล้วเข้าใช้ได้ทันที ให้ปิด Confirm email ใน Authentication → Sign In / Providers → Email (หรือยืนยันอีเมลตาม flow ของ Supabase ก่อนล็อกอิน)
ตั้ง Site URL เป็น https://fepbeam.github.io และเพิ่ม Redirect URL ของ GitHub Pages

## 4) Deploy Edge Function
ติดตั้ง Supabase CLI แล้ว login:
```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase functions deploy solomon-api --no-verify-jwt
```
ไฟล์ config.toml ปิด gateway JWT verification เฉพาะฟังก์ชันนี้ เพราะฟังก์ชันตรวจ Supabase access token เองผ่าน auth.getUser; ทุกคำขออ่าน/เขียนคะแนนใช้ service role เฉพาะฝั่ง Edge Function

## 5) ตั้งค่า Frontend
แก้ config.js:
```js
window.SOLOMON_CONFIG = Object.freeze({
  projectUrl: 'https://YOUR_PROJECT_REF.supabase.co',
  publishableKey: 'sb_publishable_...'
});
```
Commit และ push ไป main แล้วเปิด GitHub Pages:
https://fepbeam.github.io/beamfepnextgen/

## 6) ระบบและข้อจำกัด
- สมัคร/ล็อกอินผ่าน Supabase Auth
- โปรไฟล์และคะแนนทุกบัญชีเก็บใน PostgreSQL กลาง
- เกมสุ่มโจทย์ ตรวจคำตอบ และคิดคะแนนใน Edge Function
- คะแนนเขียนผ่าน service role เท่านั้น; RLS ไม่อนุญาต client เขียนคะแนนโดยตรง
- Leaderboard คำนวณอันดับรายสัปดาห์จาก score_events และอันดับตลอดกาลจาก profiles ผ่าน SQL RPC ฝั่งเซิร์ฟเวอร์ พร้อมแสดงอันดับบัญชีตัวเอง; หน้าเว็บรีเฟรชทุก 15 วินาที (near-real-time polling ไม่ใช่ push subscription)
- บันทึกอารมณ์และบันทึกส่วนตัวเดิมยังเก็บในเครื่องผู้ใช้
- สมัครสมาชิกอาจต้องยืนยันอีเมล หากเปิด email confirmation
- Supabase Free มีโควตาและอาจ pause project ที่ไม่มีกิจกรรม; ตรวจ Usage ใน Dashboard
- ห้ามเผยแพร่ service role key, database password หรือ secret ใน GitHub

## ทดสอบ
เปิดหน้าเว็บ ตรวจสมัคร/ล็อกอิน จากนั้นเล่นเกมและดูคะแนนใน Leaderboard ด้วยบัญชีอีกบัญชีหนึ่ง ตรวจ Functions → Logs และ Table Editor → profiles/score_events/game_rounds หากพบปัญหา
