@echo off
setlocal
cd /d "%~dp0"
echo Opening the isolated Field Kit shop...
python -X utf8 lab.py demo
if errorlevel 1 pause
