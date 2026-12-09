@echo off
setlocal enabledelayedexpansion
title Video NR Off - ZV-E10 II
rem Community extra (ArcaneLantern PR #13). Turns video Noise Reduction OFF (temporal + spatial).
rem Tested: raw sensor grain/chroma noise instead of the smoothed NR look. RAM-only, independent
rem of open gate. NEEDS the kit checked out at PR #13 branch (feat/wave2-quickwin-zve10ii) - the
rem main kit does NOT have this subcommand. See the README "Community extras" section.
rem Trade-off: more detail/natural grain + post-denoise control, but heavy noise at high ISO.

set "CFG=%~dp0community-kit-path.txt"
set "KITWIN="
if exist "%CFG%" set /p KITWIN=<"%CFG%"
if defined KITWIN if exist "!KITWIN!\.venv\Scripts\python.exe" goto ready
echo Enter the path to the PR#13-branch kit's "windows" folder (has setup.cmd + .venv):
set /p KITWIN=Path:
if not exist "!KITWIN!\.venv\Scripts\python.exe" ( echo ERROR: no .venv there. Run setup.cmd first. & pause & exit /b 1 )
>"%CFG%" echo !KITWIN!

:ready
cls
echo ================================================
echo    ZV-E10 II  -  Video Noise Reduction OFF (PR #13)
echo ================================================
echo.
echo  Cold boot, dial VIDEO, USB = Mass Storage.
echo  Best used at low/medium ISO, or denoise in post.
echo.
set /p x=Press ENTER when the camera is connected...

set "LOG=%TEMP%\opengate_log.txt"
break>"%LOG%"
start "LOG (technical)" powershell -NoProfile -Command "Get-Content -LiteralPath '%LOG%' -Wait"
echo Waiting for the camera...
:waitcam
powershell -NoProfile -Command "$d=Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0EE6*' -EA SilentlyContinue; if($d -and ($d|Select-Object -First 1).Status -eq 'OK'){exit 0}else{exit 1}"
if errorlevel 1 ( echo   ...not detected yet (USB = Mass Storage?) & timeout /t 2 >nul & goto waitcam )

cd /d "!KITWIN!"
(echo 1.02& echo YES) | ".venv\Scripts\python.exe" -I -B "tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py" nr-off >> "%LOG%" 2>&1
findstr /c:"steps passed" "%LOG%" >nul 2>&1
if errorlevel 1 ( echo  [FAILED] see LOG window. ) else ( echo  [OK] NR off. Revert: battery out ~10 s. )
echo.
pause
