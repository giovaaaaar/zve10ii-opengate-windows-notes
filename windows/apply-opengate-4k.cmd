@echo off
setlocal enabledelayedexpansion
title Open Gate 4K - ZV-E10 II
rem One-click: apply the 4K open gate (A6700 window) + De-Squeeze menu, in RAM.
rem Two windows: THIS one = simple instructions; a second one = technical LOG.
rem Needs the ArcaneLantern kit (setup.cmd + Zadig drivers) - see the README.

rem --- locate the kit's "windows" folder (saved in kit-path.txt, or ask once) ---
set "CFG=%~dp0kit-path.txt"
set "KITWIN="
if exist "%CFG%" set /p KITWIN=<"%CFG%"
if defined KITWIN if exist "!KITWIN!\.venv\Scripts\python.exe" goto ready
echo Enter the full path to the ArcaneLantern kit's "windows" folder
echo (it contains setup.cmd and a .venv folder):
set /p KITWIN=Path:
if not exist "!KITWIN!\.venv\Scripts\python.exe" (
  echo ERROR: no .venv found there. Run the kit's setup.cmd first.
  pause & exit /b 1
)
>"%CFG%" echo !KITWIN!

:ready
cls
echo ==================================================
echo     Sony ZV-E10 II  -  Apply 4K Open Gate
echo ==================================================
echo.
echo  Before you continue:
echo    1) Camera firmware 1.02
echo    2) Cold boot the camera (battery out ~10 seconds)
echo    3) Dial on VIDEO, USB Connection = Mass Storage
echo    4) libusb drivers installed with Zadig (see README)
echo.
echo  IMPORTANT: patch with the dial already on VIDEO, and do
echo  NOT change the dial mode afterwards. Switching Photo/Video
echo  (or sleep/reboot) clears the patch and can cause a black
echo  bar + crash. If that happens, just run this again.
echo.
set /p x=Press ENTER when the camera is connected...

set "LOG=%TEMP%\opengate_log.txt"
break>"%LOG%"
start "Open Gate - LOG (technical)" powershell -NoProfile -Command "Get-Content -LiteralPath '%LOG%' -Wait"

echo.
echo Waiting for the camera on USB...
:waitcam
powershell -NoProfile -Command "$d=Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0EE6*' -EA SilentlyContinue; if($d -and ($d|Select-Object -First 1).Status -eq 'OK'){exit 0}else{exit 1}"
if errorlevel 1 (
  echo   ...not detected yet. Check USB = Mass Storage and the cable.
  timeout /t 2 >nul
  goto waitcam
)

echo Camera found. Applying - watch the LOG window...
cd /d "!KITWIN!"
(echo 1.02& echo YES) | ".venv\Scripts\python.exe" -I -B "tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py" apply --a6700-window --dsq-menu >> "%LOG%" 2>&1

echo.
findstr /c:"steps passed" "%LOG%" >nul 2>&1
if errorlevel 1 (
  echo  [FAILED] Something went wrong - read the LOG window.
  echo  Tip: cold boot the camera and run this again.
) else (
  echo  [OK] Open gate applied. Now just RECORD - do NOT change the dial.
  echo       Format: XAVC HS 4K 24p. Revert: battery out ~10 s.
  echo       De-Squeeze Display is under Brightness Setup (anamorphic).
)
echo.
pause
