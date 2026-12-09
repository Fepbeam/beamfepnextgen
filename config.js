'use strict';
/*
 * หลัง deploy Backend บน Render แล้ว ให้นำ URL จริงมาใส่ apiBase
 * ตัวอย่าง: https://solomon-app.onrender.com
 * ห้ามใส่ slash ปิดท้าย และอย่าใส่ URL นี้เป็น Secret (เป็น public endpoint)
 */
window.SOLOMON_CONFIG = Object.freeze({
  apiBase: 'https://YOUR-SOLOMON-API.onrender.com'
});
