@echo off
setlocal enabledelayedexpansion
title Apply Open Gate 5.7K + De-Squeeze - Sony ZV-E10 II (firmware 1.02)
rem ==========================================================================
rem  One-click: apply the 5.7K open gate (5760x3840, A6700 window) PLUS the
rem  De-Squeeze Display menu (for anamorphic lenses), in RAM.
rem  NOTE: this is an UPSCALE of the ~4336x2438 video front-end, NOT true 5K
rem  detail, and it needs a fast card (up to 300 Mbps; V60 only for short
rem  clips). Reversible: battery out ~10 s.
rem
rem  Requirements: same as apply-opengate-4k.cmd (ArcaneLantern kit + setup.cmd
rem  + Zadig drivers). Before running: camera 1.02, XAVC HS 4K 24p, STILL dial,
rem  Mass Storage, COLD-BOOTED (5.7K conflicts with 4K; always start from stock).
rem ==========================================================================

set "CFG=%~dp0kit-path.txt"
set "KITWIN="
if exist "%CFG%" set /p KITWIN=<"%CFG%"
if defined KITWIN if exist "!KITWIN!\.venv\Scripts\python.exe" goto confirm

echo.
echo This tool needs the ArcaneLantern kit (not included):
echo   https://github.com/ArcaneLantern/zve10ii-open-gate-test
echo Download it and run its  windows\setup.cmd  once.
echo.
echo Paste the full path to the kit's "windows" folder, then press Enter:
set /p KITWIN=Path:
if not exist "!KITWIN!\.venv\Scripts\python.exe" (
  echo.
  echo ERROR: no .venv found at "!KITWIN!". Run setup.cmd there first.
  pause & exit /b 1
)
>"%CFG%" echo !KITWIN!

:confirm
echo.
echo About to WRITE the 5.7K open gate into the camera's RAM (reversible by a cold boot).
echo Camera must be COLD-BOOTED (stock) first, 1.02, Still dial, Mass Storage.
echo Close this window to cancel, or
pause

cd /d "!KITWIN!"
echo Applying 5.7K open gate (A6700 window) + De-Squeeze Display menu...
echo.
(echo 1.02& echo YES) | ".venv\Scripts\python.exe" -I -B "tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py" apply57 --a6700-window --dsq-menu
echo.
echo ============================================================
echo  If it says "All 5 steps passed": done. Switch to MOVIE and
echo  record SHORT clips (XAVC HS 4K 24p). De-Squeeze Display is
echo  under Brightness Setup (for anamorphic). Revert: battery out ~10 s.
echo ============================================================
pause
