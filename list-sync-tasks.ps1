# ============================================
# List Git Auto Sync Tasks
# ============================================
# Function: Display all active Git auto-sync tasks
# Usage: .\list-sync-tasks.ps1
# ============================================

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Git Auto Sync - Active Tasks" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Get all Git-Auto-Sync tasks
$tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like "Git-Auto-Sync*"}

if ($tasks.Count -eq 0) {
    Write-Host "No Git Auto Sync tasks found." -ForegroundColor Yellow
    Write-Host ""
    exit 0
}

Write-Host "Found $($tasks.Count) task(s):" -ForegroundColor Green
Write-Host ""

foreach ($task in $tasks) {
    Write-Host "Task: $($task.TaskName)" -ForegroundColor Cyan
    Write-Host "  State: $($task.State)" -ForegroundColor $(if ($task.State -eq "Running") { "Green" } elseif ($task.State -eq "Ready") { "Yellow" } else { "Red" })

    # Get task details
    $taskInfo = Get-ScheduledTaskInfo -TaskName $task.TaskName
    Write-Host "  Last Run: $($taskInfo.LastRunTime)" -ForegroundColor White
    Write-Host "  Last Result: $($taskInfo.LastTaskResult)" -ForegroundColor White
    Write-Host "  Next Run: $($taskInfo.NextRunTime)" -ForegroundColor White

    # Get action details to show repo path and branch
    $taskDetail = Get-ScheduledTask -TaskName $task.TaskName
    $action = $taskDetail.Actions[0].Arguments

    # Extract RepoPath
    if ($action -match '-RepoPath\s+"([^"]+)"') {
        Write-Host "  Repository: $($matches[1])" -ForegroundColor White
    }

    # Extract Branch
    if ($action -match '-Branch\s+"([^"]+)"') {
        Write-Host "  Branch: $($matches[1])" -ForegroundColor White
    }

    # Extract PushIntervalMinutes
    if ($action -match '-PushIntervalMinutes\s+(\d+)') {
        Write-Host "  Push Interval: $($matches[1]) minutes" -ForegroundColor White
    }

    Write-Host ""
}

Write-Host "Management Commands:" -ForegroundColor Yellow
Write-Host "  Start:  Start-ScheduledTask -TaskName '<TaskName>'" -ForegroundColor White
Write-Host "  Stop:   Stop-ScheduledTask -TaskName '<TaskName>'" -ForegroundColor White
Write-Host "  Remove: Unregister-ScheduledTask -TaskName '<TaskName>'" -ForegroundColor White
Write-Host ""
