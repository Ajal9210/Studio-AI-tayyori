@echo off
chcp 65001 >nul
if not exist "%~dp0SETUP_AND_RUN.ps1" (
    echo [XATO] SETUP_AND_RUN.ps1 topilmadi: "%~dp0"
    echo.
    echo Siz faylni WinRAR / ZIP arxiv ichidan to'g'ridan-to'g'ri ishga tushirdingiz.
    echo Iltimos, avval ZIP arxivni to'liq papkaga chiqaring ^(Extract / Izvlech^),
    echo so'ng chiqarilgan papka ichidan SETUP_AND_RUN.bat ni ishga tushiring.
    echo.
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0SETUP_AND_RUN.ps1"
echo.
pause
