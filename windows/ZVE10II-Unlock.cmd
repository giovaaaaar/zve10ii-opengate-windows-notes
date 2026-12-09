@echo off
rem ZV-E10 II Unlock - double-click to open the GUI (no install needed).
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0ZVE10II-Unlock.ps1"
