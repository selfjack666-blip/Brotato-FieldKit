@echo off
setlocal
cd /d "%~dp0"
echo Wildwave Radio - skill practice in a separate save. 1-6 select, Enter starts, Q casts.
python -B -X utf8 lab.py rehearsal
if errorlevel 1 pause
