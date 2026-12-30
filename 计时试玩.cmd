@echo off
setlocal
chcp 65001 >nul
type "%~dp0tests\playtest_notice.txt"
call "%~dp0启动游戏.cmd" --script res://tests/first_play.gd %*
exit /b %errorlevel%
