@echo off
setlocal enabledelayedexpansion
title Apply Open Gate 4K + De-Squeeze - Sony ZV-E10 II (firmware 1.02)
rem ==========================================================================
rem  One-click: apply the REAL 4K open gate (3840x2560, A6700 window) PLUS the
rem  De-Squeeze Display menu (for anamorphic lenses), in RAM.
rem  Reversible: take the battery out ~10 s to return to stock.
rem
rem  Requirements (do these once):
rem   1) Download the ArcaneLantern kit:
rem        https://github.com/ArcaneLantern/zve10ii-open-gate-test
rem   2) In its  windows\  folder run  setup.cmd  (installs .venv) and install
rem      the libusb driver with Zadig (0EE6 -> libusb-win32, 0336 -> libusbK).
rem  Before each run: camera firmware 1.02, XAVC HS 4K 24p, dial on STILL,
rem   USB = Mass Storage, cold-booted (battery out 10 s, not entered Movie).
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
echo Paste the full path to the kit's "windows" folder (it contains setup.cmd
echo and a .venv folder), then press Enter:
set /p KITWIN=Path:
if not exist "!KITWIN!\.venv\Scripts\python.exe" (
  echo.
  echo ERROR: no .venv found at "!KITWIN!". Run setup.cmd there first.
  pause & exit /b 1
)
>"%CFG%" echo !KITWIN!

:confirm
echo.
echo About to WRITE the 4K open gate into the camera's RAM (reversible by a cold boot).
echo Make sure the camera is 1.02, Still dial, Mass Storage, cold-booted.
echo Close this window to cancel, or
pause

cd /d "!KITWIN!"
echo Applying 4K open gate (A6700 window) + De-Squeeze Display menu...
echo.
(echo 1.02& echo YES) | ".venv\Scripts\python.exe" -I -B "tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py" apply --a6700-window --dsq-menu
echo.
echo ============================================================
echo  If it says "All 5 steps passed": done. Switch the camera to
echo  MOVIE and record XAVC HS 4K 24p (up to 100M). You can change
echo  SteadyShot, just don't toggle it a lot (may reboot + clear it).
echo  De-Squeeze Display (anamorphic) is under Brightness Setup.
echo  Revert: battery out ~10 s.
echo ============================================================
pause
