@echo off
setlocal enabledelayedexpansion
title Card-speed 400 cap - ZV-E10 II
rem Community extra (ArcaneLantern PR #12). Raises the card-speed cap to <=400 Mbps,
rem so a V30/V60 card can record 5.7K/300M for long clips (tested: 51s clean on a V60).
rem RAM-only. NEEDS the kit checked out at PR #12 branch (feat/wave1-bundle-zve10ii) -
rem the main kit does NOT have this subcommand. See the README "Community extras" section.
rem Two windows: this = instructions; a second = technical LOG.

set "CFG=%~dp0community-kit-path.txt"
set "KITWIN="
if exist "%CFG%" set /p KITWIN=<"%CFG%"
if defined KITWIN if exist "!KITWIN!\.venv\Scripts\python.exe" goto ready
echo Enter the path to the PR#12-branch kit's "windows" folder (has setup.cmd + .venv):
set /p KITWIN=Path:
if not exist "!KITWIN!\.venv\Scripts\python.exe" ( echo ERROR: no .venv there. Run setup.cmd first. & pause & exit /b 1 )
>"%CFG%" echo !KITWIN!

:ready
cls
echo ================================================
echo   ZV-E10 II  -  Card-speed cap 400 Mbps (PR #12)
echo ================================================
echo.
echo  Cold boot, dial VIDEO, USB = Mass Storage.
echo  Tip: for long 5.7K clips also set Proxy recording OFF.
echo  Apply the open gate / 5.7K FIRST, then run this on top.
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
(echo 1.02& echo YES) | ".venv\Scripts\python.exe" -I -B "tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py" cardspeed400 >> "%LOG%" 2>&1
findstr /c:"steps passed" "%LOG%" >nul 2>&1
if errorlevel 1 ( echo  [FAILED] see LOG window. ) else ( echo  [OK] Card cap raised. Revert: battery out ~10 s. )
echo.
pause
