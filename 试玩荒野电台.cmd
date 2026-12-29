@echo off
setlocal
cd /d "%~dp0"
echo Opening Field Kit 3.2 - Wildwave Radio...
echo Press F to start with a pet, Space to dash, R in the gold ring for a pet assist.
echo Press G to try the selected hero with a trained pet and three special items.
echo Controller: A starts a run, X brings a pet and Y tries a kit. View opens settings.
echo Loading the isolated game may take around 20 seconds.
python -X utf8 lab.py radio
if errorlevel 1 pause
