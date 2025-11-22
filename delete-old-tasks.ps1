# ============================================
# Delete Old Git Auto-Sync Tasks
# ============================================

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Checking for Git Auto-Sync tasks..." -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Get all Git Auto-Sync tasks
$tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like "Git-Auto-Sync*"}

if ($tasks.Count -eq 0) {
    Write-Host "No Git Auto-Sync tasks found." -ForegroundColor Green
    Write-Host ""
    Write-Host "Press any key to exit..."
    pause
    exit 0
}

Write-Host "Found $($tasks.Count) task(s):" -ForegroundColor Yellow
Write-Host ""

foreach ($task in $tasks) {
    $taskInfo = Get-ScheduledTaskInfo -TaskName $task.TaskName
    $taskDetail = Get-ScheduledTask -TaskName $task.TaskName
    $action = $taskDetail.Actions[0].Arguments

    # Extract RepoPath from arguments
    $repoPath = ""
    if ($action -match '-RepoPath\s+"([^"]+)"') {
        $repoPath = $matches[1]
    }

    Write-Host "  Task Name: " -NoNewline -ForegroundColor Gray
    Write-Host "$($task.TaskName)" -ForegroundColor White
    Write-Host "  Repository: " -NoNewline -ForegroundColor Gray
    Write-Host "$repoPath" -ForegroundColor White
    Write-Host "  Status: " -NoNewline -ForegroundColor Gray
    Write-Host "$($task.State)" -ForegroundColor $(if ($task.State -eq "Disabled") { "Yellow" } else { "Green" })
    Write-Host ""
}

Write-Host "================================" -ForegroundColor Red
$confirm = Read-Host "Delete ALL these tasks? (Y/N)"

if ($confirm -ne 'Y' -and $confirm -ne 'y') {
    Write-Host "Cancelled." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Press any key to exit..."
    pause
    exit 0
}

Write-Host ""
Write-Host "Deleting tasks..." -ForegroundColor Yellow
Write-Host ""

foreach ($task in $tasks) {
    try {
        # Stop the task if running
        if ($task.State -eq "Running") {
            Write-Host "  Stopping task: $($task.TaskName)..." -ForegroundColor Yellow
            Stop-ScheduledTask -TaskName $task.TaskName -ErrorAction SilentlyContinue
        }

        # Delete the task
        Write-Host "  Deleting task: $($task.TaskName)..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $task.TaskName -Confirm:$false
        Write-Host "  ✓ Deleted: $($task.TaskName)" -ForegroundColor Green
    }
    catch {
        Write-Host "  ✗ Error deleting $($task.TaskName): $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Now checking for background processes..." -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Kill related PowerShell processes
$allProcs = Get-Process -Name powershell, pwsh -ErrorAction SilentlyContinue
$killedCount = 0

foreach ($proc in $allProcs) {
    try {
        $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($proc.Id)").CommandLine

        if ($cmdLine -like "*git-auto-push*") {
            Write-Host "  Found background sync process (PID $($proc.Id))" -ForegroundColor Yellow
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            $killedCount++
            Write-Host "  ✓ Process killed" -ForegroundColor Green
        }
    } catch {
        # Cannot access process - may need admin rights
    }
}

if ($killedCount -gt 0) {
    Write-Host ""
    Write-Host "✓ Killed $killedCount background process(es)" -ForegroundColor Green
} else {
    Write-Host "  No background processes found" -ForegroundColor Gray
}

Write-Host ""
Write-Host "================================" -ForegroundColor Green
Write-Host "Cleanup Complete!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Green
Write-Host ""
Write-Host "Press any key to exit..."
pause
