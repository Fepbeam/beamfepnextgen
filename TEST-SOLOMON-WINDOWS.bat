@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo ทดสอบระบบสมัครสมาชิกและเข้าสู่ระบบ Solomon...
npm test
pause
