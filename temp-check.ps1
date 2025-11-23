# 检查Git自动同步任务

Write-Host "================================" -ForegroundColor Cyan
Write-Host "检查所有 Git-Auto-Sync 任务" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

$allTasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

if ($allTasks) {
    Write-Host "`n找到以下任务：" -ForegroundColor Green
    $allTasks | Select-Object TaskName, State | Format-Table -AutoSize
} else {
    Write-Host "`n没有找到任何 Git-Auto-Sync 任务" -ForegroundColor Yellow
}

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "检查特定任务是否存在" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# 检查任务2
Write-Host "`n[任务2] Git-Auto-Sync-CloudMusic: " -NoNewline
$task2 = Get-ScheduledTask -TaskName 'Git-Auto-Sync-CloudMusic' -ErrorAction SilentlyContinue
if ($task2) {
    Write-Host "仍然存在 ❌" -ForegroundColor Red
} else {
    Write-Host "已删除 ✅" -ForegroundColor Green
}

# 检查任务4
Write-Host "[任务4] Git-Auto-Sync-Kivy-Env: " -NoNewline
$task4 = Get-ScheduledTask -TaskName 'Git-Auto-Sync-Kivy-Env' -ErrorAction SilentlyContinue
if ($task4) {
    Write-Host "仍然存在 ❌" -ForegroundColor Red
} else {
    Write-Host "已删除 ✅" -ForegroundColor Green
}

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "检查目录Git状态" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# 检查 D:\CloudMusic
Write-Host "`n[目录1] D:\CloudMusic"
if (Test-Path "D:\CloudMusic") {
    Push-Location "D:\CloudMusic"
    $isGit = git status 2>&1
    if ($LASTEXITCODE -eq 0) {
        $branch = git branch --show-current
        Write-Host "  状态: Git仓库 (分支: $branch)" -ForegroundColor Yellow
        Write-Host "  提示: 目录仍然是Git仓库，但任务已删除" -ForegroundColor Cyan
    } else {
        Write-Host "  状态: 非Git仓库 ✅" -ForegroundColor Green
    }
    Pop-Location
} else {
    Write-Host "  状态: 目录不存在" -ForegroundColor Gray
}

# 检查 C:\Users\ddw27\Desktop\kivy_env
Write-Host "`n[目录2] C:\Users\ddw27\Desktop\kivy_env"
if (Test-Path "C:\Users\ddw27\Desktop\kivy_env") {
    Push-Location "C:\Users\ddw27\Desktop\kivy_env"
    $isGit = git status 2>&1
    if ($LASTEXITCODE -eq 0) {
        $branch = git branch --show-current
        Write-Host "  状态: Git仓库 (分支: $branch)" -ForegroundColor Yellow
        Write-Host "  提示: 目录仍然是Git仓库，但任务已删除" -ForegroundColor Cyan
    } else {
        Write-Host "  状态: 非Git仓库 ✅" -ForegroundColor Green
    }
    Pop-Location
} else {
    Write-Host "  状态: 目录不存在" -ForegroundColor Gray
}

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "检查完成！" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan
