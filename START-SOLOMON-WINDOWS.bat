@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo ==============================================
echo       SOLOMON - โซโลมอน v4.4.0
 echo ==============================================
where node >nul 2>nul
if errorlevel 1 (
  echo ไม่พบ Node.js กรุณาติดตั้ง Node.js 22.13 หรือใหม่กว่า
  echo ดาวน์โหลดได้ที่ https://nodejs.org/
  pause
  exit /b 1
)
node -e "const v=process.versions.node.split('.').map(Number);if(v[0]<22||(v[0]===22&&v[1]<13)){console.error('ต้องใช้ Node.js 22.13 ขึ้นไป');process.exit(1)}"
if errorlevel 1 (
  pause
  exit /b 1
)
echo.
echo กำลังเริ่มเซิร์ฟเวอร์ Solomon...
echo เมื่อเห็นข้อความว่า Solomon is running ให้เปิด http://localhost:3000
echo กด Ctrl+C เพื่อหยุดเซิร์ฟเวอร์
echo.
npm start
pause
