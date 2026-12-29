@echo off
setlocal
chcp 65001 >nul
echo 计时试玩使用独立空档。分段用时、操作次数、初次开战、构筑及胜负仅保存在本机 qa-output。
echo 不需要记录时请关闭窗口，直接双击启动游戏.cmd。
call "%~dp0启动游戏.cmd" --script res://tests/first_play.gd %*
exit /b %errorlevel%
