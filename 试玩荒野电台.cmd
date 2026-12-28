@echo off
setlocal
cd /d "%~dp0"
echo Opening Field Kit 2.0 - Wildwave Radio...
echo Loading the isolated game may take around 20 seconds.
python -X utf8 lab.py radio
if errorlevel 1 pause
