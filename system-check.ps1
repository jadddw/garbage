# Comprehensive System Check
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Git Auto Sync - System Check" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Check for any git-auto-push processes
Write-Host "[1] Checking for git-auto-push processes..." -ForegroundColor Yellow
$allProcesses = Get-CimInstance Win32_Process | Where-Object {
    $_.CommandLine -like '*git-auto-push*'
}

if ($allProcesses) {
    Write-Host "    [WARNING] Found $($allProcesses.Count) process(es):" -ForegroundColor Red
    $allProcesses | ForEach-Object {
        Write-Host "      PID: $($_.ProcessId)" -ForegroundColor Yellow
        $cmdLine = $_.CommandLine
        if ($cmdLine -like '*666*') {
            Write-Host "        -> Repository: 666" -ForegroundColor Gray
        } elseif ($cmdLine -like '*tool-deploy*' -or $cmdLine -like '*Git-Auto-Sync-Deploy*') {
            Write-Host "        -> Repository: tool-deploy" -ForegroundColor Gray
        } else {
            Write-Host "        -> Repository: Unknown" -ForegroundColor Gray
        }

        if ($cmdLine -like '*-OnceOnly*') {
            Write-Host "        -> Has -OnceOnly: YES (should exit soon)" -ForegroundColor Green
        } else {
            Write-Host "        -> Has -OnceOnly: NO (old zombie!)" -ForegroundColor Red
        }
    }
} else {
    Write-Host "    [OK] No git-auto-push processes running" -ForegroundColor Green
}

Write-Host ""

# 2. Check all Git Auto Sync tasks
Write-Host "[2] Checking scheduled tasks..." -ForegroundColor Yellow
$tasks = Get-ScheduledTask | Where-Object {
    $_.TaskName -like 'Git-Auto-Sync*'
}

if ($tasks) {
    Write-Host "    Found $($tasks.Count) task(s):" -ForegroundColor Cyan
    $tasks | ForEach-Object {
        $taskInfo = Get-ScheduledTaskInfo -TaskName $_.TaskName
        Write-Host ""
        Write-Host "    Task: $($_.TaskName)" -ForegroundColor White
        Write-Host "      State: $($_.State)" -ForegroundColor $(if ($_.State -eq 'Ready') { 'Green' } elseif ($_.State -eq 'Disabled') { 'Yellow' } else { 'Red' })
        Write-Host "      Last Run: $($taskInfo.LastRunTime)" -ForegroundColor Gray
        Write-Host "      Last Result: $($taskInfo.LastTaskResult)" -ForegroundColor $(if ($taskInfo.LastTaskResult -eq 0) { 'Green' } else { 'Red' })

        # Check if task has -OnceOnly parameter
        $action = $_.Actions[0]
        if ($action.Arguments -like '*-OnceOnly*') {
            Write-Host "      Has -OnceOnly: YES" -ForegroundColor Green
        } else {
            Write-Host "      Has -OnceOnly: NO (needs update!)" -ForegroundColor Red
        }
    }
} else {
    Write-Host "    [WARNING] No Git Auto Sync tasks found!" -ForegroundColor Yellow
}

Write-Host ""

# 3. Check lock files
Write-Host "[3] Checking lock files..." -ForegroundColor Yellow
$lockPaths = @(
    "C:\Users\ddw27\Desktop\666\.sync.lock",
    "C:\Tools\Git-Auto-Sync-Deploy\.sync.lock"
)

foreach ($lockPath in $lockPaths) {
    if (Test-Path $lockPath) {
        $repoName = Split-Path (Split-Path $lockPath) -Leaf
        Write-Host "    [FOUND] Lock file in: $repoName" -ForegroundColor Yellow
        $pid = Get-Content $lockPath -ErrorAction SilentlyContinue
        if ($pid) {
            Write-Host "      PID: $pid" -ForegroundColor Gray
            $proc = Get-Process -Id $pid -ErrorAction SilentlyContinue
            if ($proc) {
                Write-Host "      Process: ALIVE" -ForegroundColor Green
            } else {
                Write-Host "      Process: DEAD (stale lock!)" -ForegroundColor Red
            }
        }
    }
}

$locksFound = ($lockPaths | Where-Object { Test-Path $_ }).Count
if ($locksFound -eq 0) {
    Write-Host "    [OK] No lock files found" -ForegroundColor Green
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Check Complete" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
