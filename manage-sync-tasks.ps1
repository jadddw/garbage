# ============================================
# Git Auto Sync - Task Manager (Interactive)
# ============================================
# Function: Manage all Git auto-sync tasks in one place
# Usage: .\manage-sync-tasks.ps1
# ============================================

# Set UTF-8 encoding
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$setupScript = Join-Path $scriptDir "setup-task-scheduler-en.ps1"
$autoSyncScript = Join-Path $scriptDir "git-auto-push-en.ps1"

# Function: Display header
function Show-Header {
    Clear-Host
    Write-Host "================================" -ForegroundColor Cyan
    Write-Host "Git Auto Sync - Task Manager" -ForegroundColor Cyan
    Write-Host "================================" -ForegroundColor Cyan
    Write-Host ""
}

# Function: List all tasks
function Get-SyncTasks {
    $tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like "Git-Auto-Sync*"}
    return $tasks
}

# Function: Display tasks
function Show-Tasks {
    param($tasks)

    if ($tasks.Count -eq 0) {
        Write-Host "No sync tasks found." -ForegroundColor Yellow
        Write-Host ""
        return @()
    }

    Write-Host "Found $($tasks.Count) task(s):" -ForegroundColor Green
    Write-Host ""

    $index = 1
    $taskList = @()

    foreach ($task in $tasks) {
        $taskInfo = Get-ScheduledTaskInfo -TaskName $task.TaskName
        $taskDetail = Get-ScheduledTask -TaskName $task.TaskName
        $action = $taskDetail.Actions[0].Arguments

        # Extract info from arguments
        $repoPath = ""
        $branch = ""
        $interval = ""

        if ($action -match '-RepoPath\s+"([^"]+)"') {
            $repoPath = $matches[1]
        }
        if ($action -match '-Branch\s+"([^"]+)"') {
            $branch = $matches[1]
        }
        if ($action -match '-PushIntervalMinutes\s+(\d+)') {
            $interval = "$($matches[1]) min"
        }

        # Status icon
        $statusIcon = if ($task.State -eq "Disabled") { "[OFF]" }
                     elseif ($task.State -eq "Ready" -or $task.State -eq "Running") { "[ON]" }
                     else { "[?]" }

        Write-Host "[$index] " -NoNewline -ForegroundColor Cyan
        Write-Host "$($task.TaskName)" -ForegroundColor White
        Write-Host "    Repository: " -NoNewline -ForegroundColor Gray
        Write-Host "$repoPath" -ForegroundColor White
        Write-Host "    Branch: " -NoNewline -ForegroundColor Gray
        Write-Host "$branch" -ForegroundColor White
        Write-Host "    Interval: " -NoNewline -ForegroundColor Gray
        Write-Host "$interval" -ForegroundColor White
        Write-Host "    Status: " -NoNewline -ForegroundColor Gray
        Write-Host "$($task.State) $statusIcon" -ForegroundColor $(if ($task.State -eq "Disabled") { "Yellow" } else { "Green" })
        Write-Host ""

        $taskList += @{
            Index = $index
            Name = $task.TaskName
            State = $task.State
        }

        $index++
    }

    return $taskList
}

# Function: Toggle task state (Enable/Disable)
function Toggle-TaskState {
    param(
        [string]$TaskName,
        [string]$CurrentState
    )

    try {
        # Check if task is disabled
        $task = Get-ScheduledTask -TaskName $TaskName

        if ($task.State -eq "Disabled") {
            # Enable the task
            Enable-ScheduledTask -TaskName $TaskName | Out-Null
            Write-Host "[OK] Task enabled (auto-sync activated): $TaskName" -ForegroundColor Green
        } else {
            # Stop the task if running
            if ($task.State -eq "Running") {
                Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
                Start-Sleep -Milliseconds 500
            }
            # Disable the task
            Disable-ScheduledTask -TaskName $TaskName | Out-Null
            Write-Host "[OK] Task disabled (auto-sync stopped): $TaskName" -ForegroundColor Yellow
        }
        Start-Sleep -Seconds 1
        return $true
    }
    catch {
        Write-Host "[ERROR] Error: $($_.Exception.Message)" -ForegroundColor Red
        Start-Sleep -Seconds 2
        return $false
    }
}

# Function: Delete task
function Remove-SyncTask {
    param([string]$TaskName)

    Write-Host ""
    Write-Host "[!] WARNING: This will delete the task:" -ForegroundColor Yellow
    Write-Host "    $TaskName" -ForegroundColor White
    Write-Host ""
    $confirm = Read-Host "Are you sure? (Y/N)"

    if ($confirm -eq 'Y' -or $confirm -eq 'y') {
        try {
            Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
            Write-Host "[OK] Task deleted: $TaskName" -ForegroundColor Green
            Start-Sleep -Seconds 1
            return $true
        }
        catch {
            Write-Host "[ERROR] Error: $($_.Exception.Message)" -ForegroundColor Red
            Start-Sleep -Seconds 2
            return $false
        }
    } else {
        Write-Host "Cancelled." -ForegroundColor Yellow
        Start-Sleep -Seconds 1
        return $false
    }
}

# Function: Create new sync task (interactive)
function New-SyncTask {
    Show-Header
    Write-Host "=== Create New Sync Task ===" -ForegroundColor Cyan
    Write-Host ""

    # Step 1: Get repository path
    Write-Host "Step 1: Repository Path" -ForegroundColor Yellow
    $repoPath = Read-Host "Enter the directory path to sync"

    if (-not (Test-Path $repoPath)) {
        Write-Host "[ERROR] Path does not exist: $repoPath" -ForegroundColor Red
        Start-Sleep -Seconds 2
        return
    }

    # Step 2: Get branch name
    Write-Host ""
    Write-Host "Step 2: Branch Name" -ForegroundColor Yellow
    $defaultBranch = Split-Path -Leaf $repoPath
    $branch = Read-Host "Enter branch name (default: $defaultBranch)"
    if ([string]::IsNullOrEmpty($branch)) {
        $branch = $defaultBranch
    }

    # Step 3: Ask about auto-sync
    Write-Host ""
    Write-Host "Step 3: Auto-Sync" -ForegroundColor Yellow
    $autoSync = Read-Host "Enable auto-sync? (Y/N)"

    $taskName = "Git-Auto-Sync-$branch"

    if ($autoSync -eq 'Y' -or $autoSync -eq 'y') {
        # Step 4: Get sync interval
        Write-Host ""
        Write-Host "Step 4: Sync Interval" -ForegroundColor Yellow
        $interval = Read-Host "Enter sync interval in minutes (default: 10)"
        if ([string]::IsNullOrEmpty($interval)) {
            $interval = 10
        }

        # Create task with auto-sync
        Write-Host ""
        Write-Host "Creating task with auto-sync..." -ForegroundColor Cyan

        try {
            & $setupScript -RepoPath $repoPath -Branch $branch -TaskName $taskName -PushIntervalMinutes $interval
            Write-Host ""
            Write-Host "[OK] Task created successfully!" -ForegroundColor Green
            Write-Host "   Task Name: $taskName" -ForegroundColor White
            Write-Host "   Interval: $interval minutes" -ForegroundColor White
        }
        catch {
            Write-Host "[ERROR] Error: $($_.Exception.Message)" -ForegroundColor Red
        }
    } else {
        # Only initialize repository, no auto-sync
        Write-Host ""
        Write-Host "Initializing repository only (no auto-sync)..." -ForegroundColor Cyan

        try {
            & $autoSyncScript -RepoPath $repoPath -Branch $branch -AutoInit -OnceOnly -PushIntervalMinutes 0
            Write-Host ""
            Write-Host "[OK] Repository initialized successfully!" -ForegroundColor Green
            Write-Host "   No auto-sync task created." -ForegroundColor Yellow
        }
        catch {
            Write-Host "[ERROR] Error: $($_.Exception.Message)" -ForegroundColor Red
        }
    }

    Write-Host ""
    Write-Host "Press any key to continue..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# Main loop
while ($true) {
    Show-Header

    $tasks = Get-SyncTasks
    $taskList = Show-Tasks -tasks $tasks

    Write-Host "================================" -ForegroundColor Cyan
    Write-Host "Commands:" -ForegroundColor Yellow
    Write-Host "  [number]   - Toggle auto-sync (Enable/Disable)" -ForegroundColor White
    Write-Host "  d [number] - Delete task" -ForegroundColor Red
    Write-Host "  r          - Refresh list" -ForegroundColor White
    Write-Host "  q/ENTER    - Exit" -ForegroundColor Gray
    Write-Host "================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "To create new task, run as admin:" -ForegroundColor DarkGray
    Write-Host "  .\\setup-task-scheduler-en.ps1 -RepoPath \"C:\\path\" -Branch \"name\"" -ForegroundColor DarkGray
    Write-Host ""

    $choice = Read-Host "Your choice"

    # Exit
    if ([string]::IsNullOrEmpty($choice) -or $choice -eq 'q') {
        Write-Host "Goodbye!" -ForegroundColor Cyan
        break
    }

    # Refresh
    if ($choice -eq 'r') {
        continue
    }

    # Delete task
    if ($choice -match '^d\s+(\d+)$') {
        $index = [int]$matches[1]
        $task = $taskList | Where-Object { $_.Index -eq $index }

        if ($task) {
            Remove-SyncTask -TaskName $task.Name
        } else {
            Write-Host "Invalid task number." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
        continue
    }

    # Toggle task state
    if ($choice -match '^\d+$') {
        $index = [int]$choice
        $task = $taskList | Where-Object { $_.Index -eq $index }

        if ($task) {
            Toggle-TaskState -TaskName $task.Name -CurrentState $task.State
        } else {
            Write-Host "Invalid task number." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
        continue
    }

    Write-Host "Invalid command." -ForegroundColor Red
    Start-Sleep -Seconds 1
}
