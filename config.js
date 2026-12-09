'use strict';
/*
 * ตั้งค่าจาก Supabase Dashboard → Project Settings → API.
 * ใช้ Project URL และ Publishable Key (sb_publishable_...) เท่านั้น
 * ห้ามใส่ service_role / secret key ในไฟล์หน้าเว็บ
 */
window.SOLOMON_CONFIG = Object.freeze({
  projectUrl: '',
  publishableKey: ''
});
