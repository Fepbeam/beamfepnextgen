คู่มือ Deploy Solomon v5.1.0 (ใช้บริการฟรี)

แนวทางหลัก:
- GitHub Pages สำหรับหน้าเว็บ
- Supabase Free สำหรับ Auth, PostgreSQL และ Edge Function
- ไม่จำเป็นต้องใช้ Render หรือ Persistent Disk

ขั้นตอน:
1. Supabase SQL Editor: รันไฟล์ supabase/migrations/001_solomon_schema.sql ถึง 004_leaderboard_rpc.sql ตามลำดับ
2. Supabase Authentication: เปิด Email provider และตั้ง Site URL เป็น https://fepbeam.github.io
3. เพิ่ม Redirect URL: https://fepbeam.github.io/beamfepnextgen/**
4. Deploy Edge Function:
   supabase login
   supabase link --project-ref obvvlfdlaaatphqjvsie
   supabase functions deploy solomon-api --no-verify-jwt
5. GitHub repository → Settings → Pages → Deploy from a branch → main → /(root)
6. เปิด https://fepbeam.github.io/beamfepnextgen/

ข้อควรทราบ:
- config.js มี Project URL และ Publishable Key สำหรับ browser แล้ว
- ห้ามนำ service_role key หรือ Supabase Secret key ไปใส่ใน config.js หรือ GitHub
- หากเปิด Confirm email ผู้ใช้ต้องยืนยันอีเมลก่อนล็อกอิน
- Leaderboard ปัจจุบันรีเฟรชทุก 15 วินาที (near-real-time polling)
- ต้องทดสอบด้วยบัญชีจริงอย่างน้อย 2 บัญชีหลัง deploy
- npm test เป็น static/frontend checks เท่านั้น ยังไม่ยืนยันการเชื่อมต่อ Supabase จริง

Render เป็นทางเลือกเท่านั้น หากจำเป็นต้องใช้ให้เลือก Free plan; อย่าพึ่งพา SQLite หรือไฟล์บน Render Free เพื่อเก็บข้อมูลสมาชิก/คะแนน เพราะไฟล์อาจหายเมื่อ deploy ใหม่ ข้อมูลจริงอยู่ใน Supabase
