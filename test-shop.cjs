// 5.4 feature smoke checks
const fs = require('fs');
const html = fs.readFileSync('index.html','utf8');
const css = fs.readFileSync('styles.css','utf8');
const app = fs.readFileSync('app.js','utf8');
const api = fs.readFileSync('supabase/functions/solomon-api/index.ts','utf8');
const sql = fs.readFileSync('supabase/migrations/006_daily_shop.sql','utf8');
for (const [name,ok] of [
 ['shop navigation',html.includes('tab-shop')&&html.includes('page-shop')],
 ['equipped Title is visible and restored',html.includes('id="activeTitleBadge"')&&app.includes('function applyEquippedCosmetics')],
 ['equipped cosmetics restore after login and shop refresh',app.includes('applyEquippedCosmetics(stats)')&&app.includes('applyEquippedCosmetics(result.profile)')],
 ['blue yellow theme',css.includes('#1677c8')&&css.includes('#ffd84d')],
 ['shop client routes',app.includes('/api/shop')&&app.includes('refreshCollectibleShop')],
 ['shop guest catalogue preview',app.includes('renderShopGuestPreview')&&app.includes('shop-login-card')],
 ['friendly missing API state',app.includes('ร้านค้ากำลังเตรียมเปิดให้บริการ')&&app.includes('ลองโหลดอีกครั้ง')],
 ['daily guest mission preview',app.includes('quest-preview-note')&&app.includes('เข้าสู่ระบบเพื่อเริ่มภารกิจ')],
 ['random daily missions',api.includes('questMode:"random-daily"')&&api.includes('questsForDate(date)')],
 ['only selected daily missions can be claimed',api.includes('questsForDate(bangkokDate()).some(q=>q.id===questKey)')],
 ['shop API',api.includes('purchase_solomon_shop_item')&&api.includes('equip_solomon_shop_item')],
 ['atomic server purchase',sql.includes('for update')&&sql.includes('total_coins=total_coins-item.price')],
]) { if(!ok) throw new Error('Missing 5.4 feature: '+name); }
console.log('Solomon 5.4 feature checks passed');
