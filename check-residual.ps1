Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Checking Residuals and Extra Tasks" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check for running processes
Write-Host "[1] Checking Running Processes..." -ForegroundColor Yellow
$processes = Get-Process powershell -ErrorAction SilentlyContinue

if ($processes) {
    Write-Host "    Total PowerShell processes: $($processes.Count)" -ForegroundColor Cyan

    # Check command lines (requires admin)
    $relatedProcesses = @()
    foreach ($proc in $processes) {
        try {
            $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($proc.Id)").CommandLine
            if ($cmdLine -like "*git-auto-push*" -or $cmdLine -like "*Music\0*" -or $cmdLine -like "*Branch*0*") {
                $relatedProcesses += @{
                    Id = $proc.Id
                    CommandLine = $cmdLine
                }
            }
        } catch {
            # Can't access, skip
        }
    }

    if ($relatedProcesses.Count -gt 0) {
        Write-Host "    ❌ Found related processes:" -ForegroundColor Red
        foreach ($p in $relatedProcesses) {
            Write-Host "       PID: $($p.Id)" -ForegroundColor Yellow
            Write-Host "       CMD: $($p.CommandLine)" -ForegroundColor Gray
        }
    } else {
        Write-Host "    ✅ No related processes found" -ForegroundColor Green
    }
} else {
    Write-Host "    No PowerShell processes running" -ForegroundColor Gray
}

Write-Host ""
Write-Host "[2] Checking All Scheduled Tasks..." -ForegroundColor Yellow
Write-Host ""

$allTasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

if ($allTasks.Count -eq 0) {
    Write-Host "    No Git-Auto-Sync tasks found" -ForegroundColor Gray
    exit 0
}

$tasksToKeep = @('Git-Auto-Sync-012', 'Git-Auto-Sync-Deployment')
$tasksToDelete = @()

Write-Host "Current tasks:" -ForegroundColor Cyan
$index = 1

foreach ($task in $allTasks) {
    $keep = $tasksToKeep -contains $task.TaskName

    if ($keep) {
        Write-Host "  [$index] $($task.TaskName) - KEEP" -ForegroundColor Green
    } else {
        Write-Host "  [$index] $($task.TaskName) - DELETE" -ForegroundColor Red
        $tasksToDelete += $task.TaskName
    }

    $index++
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan

if ($tasksToDelete.Count -eq 0) {
    Write-Host "✅ No extra tasks to delete" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    exit 0
}

Write-Host "Found $($tasksToDelete.Count) task(s) to delete:" -ForegroundColor Yellow
foreach ($taskName in $tasksToDelete) {
    Write-Host "  - $taskName" -ForegroundColor Red
}
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Export list for deletion script
return $tasksToDelete
