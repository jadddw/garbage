# 杀死所有 git-auto-push 相关的进程
$ErrorActionPreference = 'Stop'

Write-Host "查找 git-auto-push 相关进程..." -ForegroundColor Yellow
Write-Host ""

# 查找所有 git-auto-push 相关的进程
$processes = Get-CimInstance Win32_Process | Where-Object {
    $_.CommandLine -like '*git-auto-push*'
}

if ($processes) {
    Write-Host "找到 $($processes.Count) 个进程:" -ForegroundColor Cyan
    $processes | ForEach-Object {
        Write-Host "  PID: $($_.ProcessId)"
        Write-Host "  命令: $($_.CommandLine)" -ForegroundColor Gray
        Write-Host ""
    }

    Write-Host "正在杀死这些进程..." -ForegroundColor Yellow
    $killed = 0
    $failed = 0

    $processes | ForEach-Object {
        try {
            Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop
            Write-Host "  [OK] 杀死 PID $($_.ProcessId)" -ForegroundColor Green
            $killed++
        } catch {
            Write-Host "  [X] 无法杀死 PID $($_.ProcessId): $_" -ForegroundColor Red
            $failed++
        }
    }

    Write-Host ""
    Write-Host "完成！杀死 $killed 个进程，失败 $failed 个" -ForegroundColor Cyan
} else {
    Write-Host "没有找到 git-auto-push 相关的进程" -ForegroundColor Green
}

# 清理锁文件
Write-Host ""
Write-Host "清理锁文件..." -ForegroundColor Yellow

$lockFiles = @(
    "C:\Users\ddw27\Desktop\666\.sync.lock",
    "C:\Tools\Git-Auto-Sync-Deploy\.sync.lock"
)

foreach ($lockFile in $lockFiles) {
    if (Test-Path $lockFile) {
        try {
            Remove-Item $lockFile -Force
            Write-Host "  [OK] 删除 $lockFile" -ForegroundColor Green
        } catch {
            Write-Host "  [X] 无法删除 $lockFile" -ForegroundColor Red
        }
    }
}

Write-Host ""
Write-Host "所有操作完成！" -ForegroundColor Green
