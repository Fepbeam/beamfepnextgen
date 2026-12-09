# Solomon · คู่มือติดตั้งและทดสอบ (v4.5)

## โครงสร้างที่ใช้จริง
- `index.js` คือ Node.js API และเว็บเซิร์ฟเวอร์
- `index.html`, `styles.css`, `app.js`, `config.js` เป็นหน้าเว็บที่เสิร์ฟจากโฟลเดอร์ราก
- `questions.json` เป็นคลังข้อสอบที่ Backend สุ่มและตรวจคำตอบ
- `DATA_DIR` ใช้เก็บฐานข้อมูล SQLite บน Persistent Disk ของ Render

## สิ่งที่แก้ใน v4.5
- แก้คำสั่งเริ่มระบบให้ใช้ `node index.js` (ไฟล์ Backend อยู่ที่ root)
- แก้ Static file root ให้เสิร์ฟไฟล์หน้าเว็บที่ root จริง ไม่อ้างโฟลเดอร์ public ที่ไม่มี
- ใช้ SQLite ที่ `/var/data/solomon.sqlite` บน Persistent Disk: ทุกบัญชีใช้ฐานข้อมูลชุดเดียวกัน
- รหัสผ่านแฮชด้วย scrypt, Session เป็น Bearer Token, Logout เพิกถอน token
- เกมตรวจคำตอบและคิดดาวบน Server เท่านั้น
- Leaderboard อ่านคะแนนจากฐานข้อมูลเดียวกันและแจ้งการเปลี่ยนแปลงผ่าน SSE
- CORS อนุญาต GitHub Pages origin `https://fepbeam.github.io`

## Deploy บน Render
1. เปิด https://dashboard.render.com/blueprint/new?repo=https://github.com/Fepbeam/beamfepnextgen
2. เลือก branch `main` หลัง merge PR นี้
3. ตรวจสอบ Web Service `solomon-beamfepnextgen` และ Persistent Disk 1 GB
4. ตรวจสอบค่าใช้จ่ายก่อนกด Apply: ใช้แผน Starter และ Persistent Disk ซึ่งมีค่าใช้จ่ายตามราคาปัจจุบันของ Render
5. รอ Deploy แล้วเปิด `https://solomon-beamfepnextgen.onrender.com/api/health`
6. ต้องได้ JSON ที่มี `ok:true`, `database:"connected"`, `auth:"bearer-token"`

## GitHub Pages (กรณีต้องการแยกหน้าเว็บ)
GitHub Pages → Settings → Pages → Deploy from a branch → `main` → `/(root)`.
จากนั้นแก้ `config.js` ให้ `apiBase` เป็น URL จริงของ Render (เช่น `https://solomon-beamfepnextgen.onrender.com`) และ push อีกครั้ง
อย่าใช้ placeholder `YOUR-SOLOMON-API`. ถ้าเปิดหน้าเว็บจาก Render เอง ให้ `apiBase:''` ตามค่าเริ่มต้น

## ทดสอบในเครื่อง
ต้องใช้ Node.js 22.13 ขึ้นไป:
```bash
npm test
```
ชุดทดสอบจะตรวจ Health/SQLite, CORS preflight, สมัครบัญชี, เข้าสู่ระบบ, token, logout, ป้องกันอีเมลซ้ำ, เกมที่ Server ตรวจคำตอบ, การบันทึกคะแนน, SSE real-time และ frontend selectors/config

## ข้อจำกัดที่ควรรู้
ระบบใช้ SQLite + Persistent Disk และออกแบบให้รัน Web Service เพียง 1 instance เพื่อให้ฐานข้อมูลและรอบเกม/SSE อยู่ใน process เดียวกัน ไม่ควรเปิด autoscaling หลาย instance; หากต้องการหลาย instance ต้องย้ายเป็น PostgreSQL และ shared pub/sub ก่อน
