@echo off
cd /d "%~dp0"
python -X utf8 tools\team_office\server.py %*
