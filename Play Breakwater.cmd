@echo off
cd /d "%~dp0"
title BREAKWATER - local browser game
where.exe python.exe >nul 2>&1
if errorlevel 1 goto portable
echo Keep this window open while playing. Close it to stop the local server.
python serve.py --open
if not errorlevel 1 exit /b 0
:portable
start "" "%~dp0index.html"
