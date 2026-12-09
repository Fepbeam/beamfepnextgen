Solomon GitHub Pages Frontend (demo/preview)

1) แก้ config.js ให้ apiBase เป็น HTTPS URL ของ Solomon Backend ที่ deploy แล้ว
2) GitHub repository > Settings > Pages
3) เลือก Deploy from a branch
4) เลือก branch main และ folder /docs แล้ว Save
5) Backend ต้องตั้ง CORS_ORIGINS เป็น ORIGIN ของหน้า Pages เช่น https://YOUR-USERNAME.github.io
   ไม่ต้องใส่ path /ชื่อ-repository/
6) เปิด URL ของหน้าเว็บและตรวจ /api/health ที่ backend

ข้อควรทราบด้านนโยบาย: GitHub ระบุว่า Pages ไม่ควรใช้กับธุรกรรมอ่อนไหว เช่น การส่งรหัสผ่าน
และไม่ใช่บริการโฮสต์แอป SaaS ที่ต้องรับข้อมูลผู้ใช้ สำหรับเปิดสมัครสมาชิกต่อสาธารณะจริง
แนะนำ deploy ทั้งหน้าเว็บและ API บน Node.js service เดียวกัน (เช่น Render) แล้วใช้ GitHub
เป็นแหล่งเก็บ source code แทนการใช้ Pages เป็นที่ให้บริการหน้าเว็บจริง
