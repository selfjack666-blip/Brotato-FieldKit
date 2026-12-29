@echo off
setlocal
cd /d "%~dp0"
echo Opening Field Kit 3.1 - Wildwave Radio...
echo Dash with Space. Press R during Overdrive to finish. Gold ring = perfect!
echo Loading the isolated game may take around 20 seconds.
python -X utf8 lab.py radio
if errorlevel 1 pause
