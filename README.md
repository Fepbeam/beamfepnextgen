# Solomon โซโลมอน v4.4.0 — GitHub + Render deployment

แพ็กเกจนี้ปรับระบบบัญชีให้รองรับ frontend แบบ static กับ Node.js API ที่แยก host กัน โดยใช้ Bearer token ใน `sessionStorage` แทนการพึ่ง third-party cookies (เบราว์เซอร์อาจบล็อก cookie ข้าม site) และตั้งค่า CORS แบบ allowlist และตรวจ same-origin หลัง reverse proxy

## สถาปัตยกรรม

- `docs/` — สำเนา frontend สำหรับ GitHub Pages (`index.html`, CSS, JS, config)
- `public/` — frontend ที่ Node.js backend เสิร์ฟแบบ same-origin (ทางเลือกที่แนะนำสำหรับ production)
- `server/` — Node.js API, SQLite, สมัคร/เข้าสู่ระบบ, เกม, leaderboard และ SSE
- `render.yaml` — Blueprint สำหรับ deploy Node.js service บน Render พร้อม persistent disk

## ทางเลือกที่แนะนำสำหรับระบบสมาชิกจริง

GitHub Pages มีข้อกำหนดว่าบริการนี้ไม่ควรใช้สำหรับธุรกรรมอ่อนไหวอย่างการส่งรหัสผ่าน และไม่ใช่ free hosting สำหรับ SaaS/เว็บไซต์ที่เก็บข้อมูลผู้ใช้เป็นหลัก ดู [GitHub Pages limits](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits)

ดังนั้นหากเปิดสมัครสมาชิกต่อสาธารณะ แนะนำให้ deploy **ทั้ง frontend และ API จาก repository นี้เป็น Render Web Service เดียวกัน** แล้วใช้ URL `https://<service>.onrender.com` เป็นเว็บหลัก ส่วน GitHub ใช้เก็บ source code และ auto-deploy เท่านั้น วิธีนี้ไม่ต้องตั้ง CORS และ API ใช้ origin เดียวกัน

## Deploy บน Render

1. Push โฟลเดอร์/ไฟล์ทั้งหมดใน ZIP ไปยัง GitHub repository ของคุณ
2. เข้า Render Dashboard แล้วเลือก **New → Blueprint** จากนั้นเชื่อม repository นี้
3. Render จะอ่าน `render.yaml` ซึ่งตั้งค่า Node runtime, `npm install`, `npm start`, health check `/api/health`, region Singapore และ persistent disk ที่ `/var/data`
4. ตอนสร้าง Blueprint ระบบจะถามค่า `CORS_ORIGINS` ให้กรอก origin ของ GitHub Pages หากจะใช้ frontend แยกโดเมน เช่น `https://YOUR-USERNAME.github.io` (ห้ามใส่ path `/REPOSITORY/`)
5. รอ service deploy เสร็จ เปิด `https://ชื่อ-service.onrender.com/api/health` ต้องเห็น `"ok":true` และ `"version":"4.4.0"`
6. ถ้าใช้หน้าเว็บบน Render ให้เปิด `https://ชื่อ-service.onrender.com` ได้เลย — `public/config.js` จะใช้ API same-origin โดยอัตโนมัติ ไม่จำเป็นต้องเพิ่ม Render origin ลง CORS allowlist

### หมายเหตุเรื่องฐานข้อมูล

SQLite เขียนไฟล์ที่ `DATA_DIR`. Render service นี้กำหนด persistent disk `/var/data` ไว้แล้ว และใช้ instance เดียว เพื่อให้บัญชี/คะแนนไม่หายเมื่อ deploy หรือ restart. Render ระบุว่า persistent disk ใช้ได้กับ paid service และ disk ใช้ร่วมกันข้าม instance หรือ autoscaling ไม่ได้; หากต้องการ scale หลาย instance ควรย้ายไป managed Postgres. ดู [Render Persistent Disks](https://render.com/docs/disks)

## หากต้องการทดสอบ frontend บน GitHub Pages แยกจาก API

> ใช้เพื่อ preview/ทดสอบเท่านั้น โปรดอ่านข้อจำกัด GitHub Pages ข้างต้นก่อนเปิดระบบสมัครสมาชิกให้คนทั่วไป

1. เปิดไฟล์ `docs/config.js`
2. เปลี่ยนค่า `apiBase` จาก `https://YOUR-SOLOMON-API.onrender.com` เป็น URL HTTPS จริงของ backend เช่น `https://solomon-app.onrender.com` (ไม่ใส่ slash ท้าย)
3. Push การแก้ `docs/config.js` ขึ้น GitHub
4. ไปที่ repository → **Settings → Pages**
5. เลือก **Deploy from a branch** → branch `main` → folder `/docs` → Save
6. ตรวจ origin ของหน้า Pages โดยทั่วไป project site จะมีรูปแบบ `https://OWNER.github.io/REPOSITORY/`; ค่า CORS ใช้เฉพาะ origin คือ `https://OWNER.github.io` ไม่ใส่ path
7. กลับไป Render → Service → Environment → แก้ `CORS_ORIGINS` เป็น `https://OWNER.github.io` หรือ custom domain ที่ Pages ใช้ แล้ว Save/Deploy
8. เปิดหน้า Pages ใหม่และทดสอบสมัคร/ล็อกอินด้วยบัญชีทดสอบเท่านั้น

ระบบส่ง `Authorization: Bearer <token>` ใน API request. CORS preflight อนุญาต `Content-Type` และ `Authorization`. ไม่ใช้ third-party cookie สำหรับ auth.

## Local development / ทดสอบบน PC

ต้องใช้ Node.js `22.13.0` ขึ้นไป.

```bash
npm test
npm start
```

จากนั้นเปิด `http://localhost:3000`. API health: `http://localhost:3000/api/health`.

## API auth details

- `POST /api/auth/register` → `{ user, token }`
- `POST /api/auth/login` → `{ user, token }`
- `GET /api/me` ต้องส่ง `Authorization: Bearer <token>`
- `POST /api/auth/logout` เพิกถอน token ในฐานข้อมูล
- token เก็บใน `sessionStorage` ของ tab ปัจจุบัน ไม่ใช่ `localStorage`
- password hash ใช้ scrypt; token ที่เก็บใน SQLite เป็น SHA-256 hash
- CORS origin เป็น allowlist ต้องใส่ origin แบบตรงตัว

## Important

- อย่า commit `.env`, password, token หรือไฟล์ฐานข้อมูลขึ้น GitHub
- อย่าลบ Render disk/SQLite volume หากต้องการรักษาบัญชีและคะแนน
- ชุดนี้ยังไม่มี email verification หรือ forgot-password flow
- ก่อนเปิดใช้งานจริง ควรเพิ่ม email verification, password reset, backups และ security monitoring
