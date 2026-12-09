คู่มือ Deploy Solomon v5.1.0 (ใช้บริการฟรี)

แนวทางหลัก:
- GitHub Pages สำหรับหน้าเว็บ
- Supabase Free สำหรับ Auth, PostgreSQL และ Edge Function
- ไม่จำเป็นต้องใช้ Render หรือ Persistent Disk
- ไม่ต้องเปิด Terminal บน Chromebook ก็ Deploy Edge Function ได้ผ่าน GitHub Actions

1) ตั้งค่า Supabase ครั้งแรก
1. เปิด Supabase Dashboard ของโปรเจกต์
2. เข้า SQL Editor แล้วรันไฟล์ตามลำดับ:
   - supabase/migrations/001_solomon_schema.sql
   - supabase/migrations/002_seed_questions.sql
   - supabase/migrations/003_game_rounds.sql
   - supabase/migrations/004_leaderboard_rpc.sql
3. ไปที่ Authentication → Sign In / Providers → Email แล้วเปิด Email provider
4. ตั้ง Site URL เป็น https://fepbeam.github.io
5. เพิ่ม Redirect URL: https://fepbeam.github.io/beamfepnextgen/**

2) ตั้งค่าให้ GitHub Deploy Edge Function แทนการใช้ Terminal
1. ใน Supabase Dashboard เปิด Account → Access Tokens แล้วสร้าง Access Token
2. คัดลอก token เก็บไว้เป็นความลับ ห้ามส่งให้ผู้อื่นหรือใส่ในไฟล์โค้ด
3. เปิด GitHub repository → Settings → Secrets and variables → Actions → New repository secret
4. สร้าง Secret ชื่อ SUPABASE_ACCESS_TOKEN แล้ววาง token จาก Supabase
5. สร้าง Secret อีกตัวชื่อ SUPABASE_PROJECT_ID แล้วใส่ค่า obvvlfdlaaatphqjvsie
6. หลังจาก PR นี้ถูกรวมเข้า main แล้ว GitHub Actions จะ Deploy solomon-api อัตโนมัติเมื่อมีการแก้ไฟล์ Edge Function หรือ supabase/config.toml
7. หากต้องการสั่ง Deploy เอง: GitHub → Actions → Deploy Solomon Supabase Edge Function → Run workflow

3) เผยแพร่หน้าเว็บ
1. GitHub repository → Settings → Pages
2. เลือก Deploy from a branch → main → /(root) → Save
3. เปิด https://fepbeam.github.io/beamfepnextgen/

ข้อควรทราบ:
- config.js มี Project URL และ Publishable Key สำหรับ browser แล้ว
- ห้ามนำ service_role key หรือ Supabase Secret key ไปใส่ใน config.js หรือ GitHub
- SUPABASE_ACCESS_TOKEN ต้องเก็บเฉพาะใน GitHub Actions Secrets เท่านั้น
- supabase/config.toml ตั้ง verify_jwt = false เฉพาะ solomon-api; โค้ดฟังก์ชันตรวจ Supabase access token ด้วย auth.getUser() เอง
- หากเปิด Confirm email ผู้ใช้ต้องยืนยันอีเมลก่อนล็อกอิน
- Leaderboard ปัจจุบันรีเฟรชทุก 15 วินาที (near-real-time polling ไม่ใช่ push realtime)
- ต้องทดสอบสมัคร/ล็อกอิน เล่นเกม และ Leaderboard ด้วยบัญชีจริงอย่างน้อย 2 บัญชี
- npm test เป็น static/frontend checks เท่านั้น ยังไม่ยืนยันการเชื่อมต่อ Supabase จริง

Render เป็นทางเลือกเท่านั้น ไม่จำเป็นต่อระบบหลัก หากใช้ Render Free อย่าพึ่งพาไฟล์ในเครื่องหรือ SQLite เพื่อเก็บข้อมูลสมาชิก/คะแนน เพราะข้อมูลอาจหายเมื่อสร้าง service ใหม่ ข้อมูลจริงอยู่ใน Supabase
