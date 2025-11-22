# ============================================
# 创建Windows任务计划程序
# ============================================
# 功能: 自动创建定期运行Git同步的计划任务
# 使用: 右键以管理员身份运行此脚本
# ============================================

param(
    [Parameter(Mandatory=$true)]
    [string]$RepoPath,

    [Parameter(Mandatory=$false)]
    [string]$Branch = "main",

    [Parameter(Mandatory=$false)]
    [string]$TaskName = "Git-Auto-Sync",

    [Parameter(Mandatory=$false)]
    [int]$IntervalMinutes = 30
)

# 检查管理员权限
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "错误: 此脚本需要管理员权限" -ForegroundColor Red
    Write-Host "请右键选择 '以管理员身份运行'" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Git 自动同步 - 任务计划程序设置" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# 获取当前脚本目录
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$autoSyncScript = Join-Path $scriptDir "git-auto-push.ps1"

# 检查脚本是否存在
if (-not (Test-Path $autoSyncScript)) {
    Write-Host "错误: 找不到 git-auto-push.ps1" -ForegroundColor Red
    Write-Host "请确保所有脚本文件在同一目录" -ForegroundColor Yellow
    pause
    exit 1
}

# 检查仓库路径
if (-not (Test-Path $RepoPath)) {
    Write-Host "错误: 仓库路径不存在: $RepoPath" -ForegroundColor Red
    pause
    exit 1
}

# 自动创建 .gitignore（安全机制：防止推送整个目录）
$gitignorePath = Join-Path $RepoPath ".gitignore"
if (-not (Test-Path $gitignorePath)) {
    Write-Host ""
    Write-Host "警告: 未找到 .gitignore 文件！" -ForegroundColor Yellow
    Write-Host "正在创建保护性 .gitignore 以防止意外推送..." -ForegroundColor Yellow

    # 创建默认 .gitignore（UTF-8 无 BOM 编码）
    $gitignoreContent = @"
# Git 自动同步脚本自动生成
# 防止意外推送不需要的文件

# 默认忽略所有（安全机制）
*
*/

# 常见需要忽略的目录
.vscode/
.idea/
node_modules/
__pycache__/
*.pyc
.DS_Store
Thumbs.db
desktop.ini

# Windows 临时文件
~$*
*.tmp
*.temp
nul

# Git 自动同步部署包（通常不需要同步）
Claude-Git-Auto-Sync-Windows/

# 保留 .gitignore 本身
!.gitignore

# 待办: 添加你要追踪的目录/文件
# 示例: !my-project/
#       !my-project/**
"@

    # 使用 UTF-8 编码写入（无 BOM）
    [System.IO.File]::WriteAllText($gitignorePath, $gitignoreContent, [System.Text.UTF8Encoding]::new($false))

    Write-Host "✓ 已创建保护性 .gitignore" -ForegroundColor Green
    Write-Host "  位置: $gitignorePath" -ForegroundColor Gray
    Write-Host ""
    Write-Host "重要: 请编辑 .gitignore 指定要追踪的内容！" -ForegroundColor Yellow
    Write-Host "示例: 添加 '!000/' 以只追踪 000 目录" -ForegroundColor Yellow
    Write-Host ""

    $continue = Read-Host "继续任务设置? (Y/N)"
    if ($continue -ne 'Y' -and $continue -ne 'y') {
        Write-Host "设置已取消。请先编辑 .gitignore 文件。" -ForegroundColor Yellow
        pause
        exit 0
    }
}

Write-Host "配置信息:" -ForegroundColor Green
Write-Host "  仓库路径: $RepoPath" -ForegroundColor White
Write-Host "  分支: $Branch" -ForegroundColor White
Write-Host "  任务名称: $TaskName" -ForegroundColor White
Write-Host "  运行间隔: $IntervalMinutes 分钟" -ForegroundColor White
Write-Host ""

# 删除已存在的任务
try {
    $existingTask = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Write-Host "检测到已存在的任务，正在删除..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
        Write-Host "旧任务已删除" -ForegroundColor Green
    }
}
catch {
    # 忽略错误
}

# 创建任务动作
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$autoSyncScript`" -RepoPath `"$RepoPath`" -Branch `"$Branch`" -OnceOnly"

# 创建触发器 (每隔指定分钟运行一次)
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes $IntervalMinutes)

# 创建设置
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -RunOnlyIfNetworkAvailable

# 创建主体 (当前用户)
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -RunLevel Highest

# 注册任务
try {
    Register-ScheduledTask `
        -TaskName $TaskName `
        -Action $action `
        -Trigger $trigger `
        -Settings $settings `
        -Principal $principal `
        -Description "自动同步Git仓库: $RepoPath" `
        -Force

    Write-Host ""
    Write-Host "================================" -ForegroundColor Green
    Write-Host "任务创建成功！" -ForegroundColor Green
    Write-Host "================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "任务将每 $IntervalMinutes 分钟运行一次" -ForegroundColor Cyan
    Write-Host "你可以在 '任务计划程序' 中查看和管理此任务" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "管理命令:" -ForegroundColor Yellow
    Write-Host "  查看任务: Get-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  启动任务: Start-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  停止任务: Stop-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  删除任务: Unregister-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host ""

    # 询问是否立即测试
    $test = Read-Host "是否立即测试运行一次？(Y/N)"
    if ($test -eq 'Y' -or $test -eq 'y') {
        Write-Host "正在运行测试..." -ForegroundColor Cyan
        Start-ScheduledTask -TaskName $TaskName
        Write-Host "测试任务已启动，请检查日志确认" -ForegroundColor Green
    }
}
catch {
    Write-Host ""
    Write-Host "错误: 任务创建失败" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    pause
    exit 1
}

Write-Host ""
Write-Host "按任意键退出..." -ForegroundColor Gray
pause
