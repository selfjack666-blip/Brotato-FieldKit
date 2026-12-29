@echo off
setlocal
cd /d "%~dp0"
echo Opening Field Kit 3.1 - Wildwave Radio...
echo Press F to start with a pet, Space to dash, R in the gold ring for a pet assist.
echo Loading the isolated game may take around 20 seconds.
python -X utf8 lab.py radio
if errorlevel 1 pause
