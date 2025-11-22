# ============================================
# Delete Single Git Auto-Sync Task
# ============================================

param(
    [string]$TaskName = "Git-Auto-Sync",
    [string]$RepoPath = "D:\TEST"
)

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Deleting Git Auto-Sync Task" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check if task exists
$task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue

if (-not $task) {
    Write-Host "Task '$TaskName' not found." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Press any key to exit..."
    pause
    exit 0
}

Write-Host "Found task:" -ForegroundColor Yellow
Write-Host "  Task Name: $TaskName" -ForegroundColor White
Write-Host "  Status: $($task.State)" -ForegroundColor White
Write-Host ""

Write-Host "Step 1: Stopping task..." -ForegroundColor Yellow
try {
    if ($task.State -eq "Running") {
        Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
        Write-Host "  ✓ Task stopped" -ForegroundColor Green
    } else {
        Write-Host "  (Task not running)" -ForegroundColor Gray
    }
} catch {
    Write-Host "  ! Could not stop task (it may not be running)" -ForegroundColor Yellow
}
Write-Host ""

Write-Host "Step 2: Deleting task..." -ForegroundColor Yellow
try {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    Write-Host "  ✓ Task deleted successfully" -ForegroundColor Green
} catch {
    Write-Host "  ✗ Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Press any key to exit..."
    pause
    exit 1
}
Write-Host ""

Write-Host "Step 3: Killing background processes..." -ForegroundColor Yellow
$allProcs = Get-Process -Name powershell, pwsh -ErrorAction SilentlyContinue
$killedCount = 0

foreach ($proc in $allProcs) {
    try {
        $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($proc.Id)").CommandLine

        if ($cmdLine -like "*git-auto-push*") {
            # Normalize paths for comparison
            $normalizedRepo = $RepoPath -replace '\\', '/'
            $normalizedCmd = $cmdLine -replace '\\', '/'

            if ($normalizedCmd -like "*$normalizedRepo*") {
                Write-Host "  Found process (PID $($proc.Id)) syncing: $RepoPath" -ForegroundColor Yellow
                Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
                $killedCount++
                Write-Host "  ✓ Process killed" -ForegroundColor Green
            }
        }
    } catch {
        # Cannot access process
    }
}

if ($killedCount -gt 0) {
    Write-Host ""
    Write-Host "  ✓ Killed $killedCount background process(es)" -ForegroundColor Green
} else {
    Write-Host "  (No related background processes found)" -ForegroundColor Gray
}

Write-Host ""
Write-Host "================================" -ForegroundColor Green
Write-Host "Cleanup Complete!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Green
Write-Host ""
Write-Host "Task '$TaskName' has been removed." -ForegroundColor White
Write-Host "Repository: $RepoPath" -ForegroundColor White
Write-Host ""
Write-Host "Press any key to exit..."
pause
