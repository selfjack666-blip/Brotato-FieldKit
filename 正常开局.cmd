@echo off
setlocal
cd /d "%~dp0"
echo Opening the game menu with Field Kit 3.3 in the isolated profile...
python -X utf8 lab.py play
if errorlevel 1 pause
