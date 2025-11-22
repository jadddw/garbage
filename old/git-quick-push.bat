@echo off
REM ============================================
REM Git 快速推送脚本 (批处理版本)
REM ============================================
REM 功能: 快速提交并推送当前目录的所有变化
REM 使用: git-quick-push.bat "提交信息"
REM ============================================

chcp 65001 >nul
setlocal enabledelayedexpansion

REM 检查是否提供了提交信息
if "%~1"=="" (
    echo [错误] 请提供提交信息
    echo 用法: git-quick-push.bat "你的提交信息"
    exit /b 1
)

echo.
echo ================================
echo Git 快速推送工具
echo ================================
echo.

REM 检查是否在Git仓库中
git status >nul 2>&1
if errorlevel 1 (
    echo [错误] 当前目录不是Git仓库
    exit /b 1
)

REM 显示当前状态
echo [1/4] 检查状态...
git status --short

REM 添加所有变化
echo.
echo [2/4] 添加所有变化...
git add -A
if errorlevel 1 (
    echo [错误] git add 失败
    exit /b 1
)

REM 提交
echo.
echo [3/4] 提交变化...
git commit -m "%~1"
if errorlevel 1 (
    echo [警告] 可能没有变化需要提交
)

REM 推送
echo.
echo [4/4] 推送到远程仓库...
git push
if errorlevel 1 (
    echo [错误] 推送失败，请检查网络或权限
    exit /b 1
)

echo.
echo ================================
echo [成功] 所有操作完成！
echo ================================
echo.

endlocal
