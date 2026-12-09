# Solomon 5.3.0 — ระบบ EXP, ภารกิจรายวัน และกล้องบันทึกวันนี้

เอกสารนี้อธิบายการเปิดใช้งานฟีเจอร์ใน Pull Request #5 ของ `Fepbeam/beamfepnextgen`

## ลำดับเปิดใช้งาน

1. Merge Pull Request #4 ก่อน เพราะเป็นการแก้ระบบสมัครสมาชิกโดยไม่ยืนยันอีเมล
2. Merge Pull Request #5 หลังจาก PR #4 รวมเข้า `main` แล้ว
3. เปิด Supabase SQL Editor ของโปรเจกต์ แล้วนำไฟล์ `supabase/migrations/005_daily_gamification.sql` ไปวางและกด Run หลังจาก migrations 001–004 ทำงานครบแล้ว
4. ตรวจ GitHub Actions ให้ workflow `Deploy Solomon Supabase Edge Function` ผ่าน และ workflow `Solomon backend and frontend tests` ผ่าน
5. รอ GitHub Pages workflow ผ่าน แล้วเปิดเว็บไซต์และทดสอบด้วยบัญชีจริง

ไม่ต้องใช้ Terminal สำหรับขั้นตอนเหล่านี้

## สิ่งที่เพิ่ม

- Daily Check-in ใช้วันตามเวลาไทย (Asia/Bangkok) ให้ XP/เหรียญ และนับ Streak ต่อเนื่อง
- Daily Quests: Focus 25 นาที, Calm 10 นาที, ตอบถูก 5 ข้อ, เล่นเกมดาว 1 รอบ และบันทึกอารมณ์ 1 ครั้ง
- Focus milestones: 25, 50 และ 120 นาทีต่อวัน
- Calm milestones: 10, 30 และ 60 นาทีต่อวัน
- Quiz: +5 XP และ +2 เหรียญต่อคำตอบถูก พร้อมโบนัสสตรีก และโบนัสเมื่อจบรอบ
- Star Game: รับ XP/เหรียญต่อคำตอบถูก และดาว/โบนัสเมื่อจบรอบ
- Level คำนวณจาก EXP: `floor(sqrt(totalXp / 100)) + 1`
- Leaderboard แสดง EXP และ Level รีเฟรชทุก 15 วินาทีบนแผน Supabase Free
- ภาพจากกล้องบันทึกใน local storage ของอุปกรณ์นี้เท่านั้น ไม่อัปโหลดขึ้น Supabase

## สูตรรางวัล

| กิจกรรม | รางวัลพื้นฐาน |
|---|---|
| Daily Check-in | 20 XP + 10 เหรียญ และโบนัส Streak เพิ่มสูงสุด 10 วัน |
| Focus | 2 XP/นาที และ 1 เหรียญต่อ 10 นาที |
| Calm | 0.5 XP/นาที และ 1 เหรียญต่อ 15 นาที |
| Quiz ตอบถูก | 5 XP + 2 เหรียญต่อข้อ |
| Quiz จบรอบ | 10 XP + 5 เหรียญ หรือ 20 XP + 10 เหรียญเมื่อถูกทุกข้อ |
| Star Game ตอบถูก | 5 XP + 2 เหรียญต่อข้อ และยังสะสมดาวตามความยาก |
| Star Game จบรอบ | 10 XP + 5 เหรียญ |

รางวัล Milestone และ Daily Quest จะเพิ่มแยกจากรางวัลพื้นฐาน

## กล้องและความเป็นส่วนตัว

ทุกครั้งที่กดปุ่มถ่ายภาพ ระบบจะแสดง Consent Dialog ก่อนเสมอ โดยจะเรียก `getUserMedia` เฉพาะเมื่อผู้ใช้กด “ยืนยัน / อนุญาต” เท่านั้น หากกดยกเลิก ระบบจะไม่เปิดกล้อง ภาพถ่ายถูกปรับขนาดและเก็บไว้ในเบราว์เซอร์ของอุปกรณ์ปัจจุบันเท่านั้น

## หมายเหตุการทดสอบ

GitHub Actions ตรวจ JavaScript syntax และ regression checks ได้ แต่ยังต้องทดสอบสมัครสมาชิก, รับเช็กอิน, ทำ Focus/Calm จนครบเวลา, Quiz, Star Game และ Leaderboard กับ Supabase จริงหลัง migration 005 และ Edge Function deploy ผ่านแล้ว
