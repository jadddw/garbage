# ============================================
# Git Auto Sync - Task Manager
# ============================================
# Comprehensive management tool for Git auto-sync tasks
# Features: List, Delete (removes task + cleans local Git)
# Note: To pause syncing without deleting, use Stop-ScheduledTask
# ============================================

param(
    [Parameter(Mandatory=$false)]
    [string]$Action = "",  # list, delete

    [Parameter(Mandatory=$false)]
    [string]$TaskName = ""
)

$ErrorActionPreference = 'Stop'

# Check administrator privileges
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "ERROR: This script requires administrator privileges" -ForegroundColor Red
    Write-Host "Please right-click and select 'Run as Administrator'" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# ============================================
# Helper Functions
# ============================================

function Show-Header {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Git Auto Sync - Task Manager" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
}

function Get-TaskInfo {
    param([string]$Name)

    $task = Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue
    if (-not $task) {
        return $null
    }

    # Parse repository path and branch from task arguments
    $arguments = $task.Actions[0].Arguments

    if ($arguments -match '-RepoPath\s+"([^"]+)"') {
        $repoPath = $matches[1].Trim()
    } else {
        $repoPath = "Unknown"
    }

    if ($arguments -match '-Branch\s+"([^"]+)"') {
        $branch = $matches[1].Trim()
    } elseif ($arguments -match '-Branch\s+(\S+)') {
        $branch = $matches[1].Trim()
    } else {
        $branch = "Unknown"
    }

    if ($arguments -match '-PushIntervalMinutes\s+(\d+)') {
        $interval = $matches[1]
    } else {
        $interval = "Unknown"
    }

    return @{
        Name = $Name
        State = $task.State
        RepoPath = $repoPath
        Branch = $branch
        Interval = $interval
    }
}

function Show-AllTasks {
    Write-Host "Current Git Auto-Sync Tasks:" -ForegroundColor Yellow
    Write-Host ""

    $tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

    if ($tasks.Count -eq 0) {
        Write-Host "  No tasks found" -ForegroundColor Gray
        return @()
    }

    $taskInfoList = @()
    $index = 1

    foreach ($task in $tasks) {
        $info = Get-TaskInfo -Name $task.TaskName
        $taskInfoList += $info

        $stateColor = if ($info.State -eq 'Running') { 'Green' } elseif ($info.State -eq 'Ready') { 'Cyan' } else { 'Gray' }

        Write-Host "[$index] $($info.Name)" -ForegroundColor White
        Write-Host "    Repository: $($info.RepoPath)" -ForegroundColor Gray
        Write-Host "    Branch: $($info.Branch)" -ForegroundColor Gray
        Write-Host "    Interval: $($info.Interval) min" -ForegroundColor Gray
        Write-Host "    Status: $($info.State)" -ForegroundColor $stateColor
        Write-Host ""

        $index++
    }

    return $taskInfoList
}

function Remove-TaskAndCleanGit {
    param([string]$Name)

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Red
    Write-Host " Delete Task and Clean Git Repository" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""

    $info = Get-TaskInfo -Name $Name
    if (-not $info) {
        Write-Host "ERROR: Task not found: $Name" -ForegroundColor Red
        return $false
    }

    Write-Host "Task Information:" -ForegroundColor Cyan
    Write-Host "  Name: $($info.Name)"
    Write-Host "  Repository: $($info.RepoPath)"
    Write-Host "  Branch: $($info.Branch)"
    Write-Host "  State: $($info.State)"
    Write-Host ""

    # Check if directory exists and is a Git repository
    $repoPath = $info.RepoPath
    $gitPath = Join-Path $repoPath ".git"

    if (-not (Test-Path $repoPath)) {
        Write-Host "Note: Repository directory does not exist" -ForegroundColor Gray
        Write-Host ""
    } elseif (-not (Test-Path $gitPath)) {
        Write-Host "Note: Directory is not a Git repository" -ForegroundColor Gray
        Write-Host ""
    } else {
        # Get Git repository info
        Push-Location $repoPath
        try {
            $branch = git branch --show-current 2>$null
            $fileCount = (Get-ChildItem -Recurse -File -Force | Measure-Object).Count
            $gitSize = (Get-ChildItem $gitPath -Recurse -Force | Measure-Object -Property Length -Sum).Sum
            $gitSizeMB = [math]::Round($gitSize / 1MB, 2)

            Write-Host "Git Repository Details:" -ForegroundColor Cyan
            Write-Host "  Current Branch: $branch"
            Write-Host "  Total Files: $fileCount"
            Write-Host "  .git Folder Size: $gitSizeMB MB"
            Write-Host ""
        }
        catch {
            Write-Host "Warning: Could not read Git repository details" -ForegroundColor Yellow
            Write-Host ""
        }
        finally {
            Pop-Location
        }
    }

    Write-Host "This will:" -ForegroundColor Red
    Write-Host "  ✓ Delete the scheduled task" -ForegroundColor White
    Write-Host "  ✓ Stop automatic syncing" -ForegroundColor White
    Write-Host "  ✓ Remove .git folder (convert to normal folder)" -ForegroundColor White
    Write-Host "  ✗ Your files will be kept (only .git removed)" -ForegroundColor Cyan
    Write-Host ""

    Write-Host "WARNING: This will remove all Git history!" -ForegroundColor Red
    Write-Host "You will NOT be able to use git commands in this directory anymore." -ForegroundColor Red
    Write-Host ""

    $confirm = Read-Host "Are you sure? Type 'YES' to confirm"
    if ($confirm -ne 'YES') {
        Write-Host "Cancelled (must type 'YES' to confirm)" -ForegroundColor Gray
        return $false
    }

    try {
        # Step 1: Remove scheduled task
        Write-Host ""
        Write-Host "[1/3] Removing scheduled task..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $Name -Confirm:$false
        Write-Host "      ✓ Task deleted" -ForegroundColor Green

        # Step 2: Remove .git folder
        $gitCleaned = $false
        if (Test-Path $gitPath) {
            Write-Host "[2/3] Removing .git folder..." -ForegroundColor Yellow
            Remove-Item -Path $gitPath -Recurse -Force -ErrorAction Stop
            Write-Host "      ✓ .git folder removed" -ForegroundColor Green
            Write-Host "      ✓ Freed: $gitSizeMB MB" -ForegroundColor Green
            $gitCleaned = $true
        } else {
            Write-Host "[2/3] No .git folder found (skipped)" -ForegroundColor Gray
        }

        # Step 3: Remove .gitignore file (auto-generated by sync system)
        $gitignorePath = Join-Path $repoPath ".gitignore"
        if (Test-Path $gitignorePath) {
            Write-Host "[3/3] Removing .gitignore file..." -ForegroundColor Yellow
            Remove-Item -Path $gitignorePath -Force -ErrorAction Stop
            Write-Host "      ✓ .gitignore removed" -ForegroundColor Green
        } else {
            Write-Host "[3/3] No .gitignore file found (skipped)" -ForegroundColor Gray
        }

        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host " Deletion Complete!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "  ✓ Scheduled task deleted" -ForegroundColor Green
        if ($gitCleaned) {
            Write-Host "  ✓ .git folder removed" -ForegroundColor Green
        }
        Write-Host "  ✓ .gitignore removed" -ForegroundColor Green
        Write-Host "  ✓ Directory converted to normal folder" -ForegroundColor Green
        Write-Host "  ✓ Your files are safe (kept)" -ForegroundColor Green
        Write-Host ""
        Write-Host "  Location: $repoPath" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Note: Remote repository on GitHub is unchanged" -ForegroundColor Gray
        Write-Host ""

        return $true
    }
    catch {
        Write-Host ""
        Write-Host "ERROR: Operation failed" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        return $false
    }
}

# ============================================
# Main Menu
# ============================================

Show-Header

if ([string]::IsNullOrEmpty($Action)) {
    # Interactive mode

    while ($true) {
        $taskList = Show-AllTasks

        if ($taskList.Count -eq 0) {
            Write-Host "No tasks to manage" -ForegroundColor Gray
            Write-Host ""
            Read-Host "Press Enter to exit"
            exit 0
        }

        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host "Actions:" -ForegroundColor Yellow
        Write-Host "  [D] Delete task and clean Git repository" -ForegroundColor White
        Write-Host "  [Q] Quit" -ForegroundColor White
        Write-Host ""
        Write-Host "Note: To keep the task but stop syncing, use:" -ForegroundColor Gray
        Write-Host "      Stop-ScheduledTask -TaskName '<task-name>'" -ForegroundColor Gray
        Write-Host ""

        $action = Read-Host "Select action"

        if ($action -eq 'Q' -or $action -eq 'q') {
            Write-Host "Goodbye!" -ForegroundColor Gray
            exit 0
        }

        if ($action -ne 'D' -and $action -ne 'd') {
            Write-Host "Invalid action. Use 'D' to delete or 'Q' to quit." -ForegroundColor Red
            Write-Host ""
            continue
        }

        $taskIndex = Read-Host "Enter task number (1-$($taskList.Count))"

        try {
            $index = [int]$taskIndex - 1
            if ($index -lt 0 -or $index -ge $taskList.Count) {
                Write-Host "Invalid task number" -ForegroundColor Red
                Write-Host ""
                continue
            }
        }
        catch {
            Write-Host "Invalid input" -ForegroundColor Red
            Write-Host ""
            continue
        }

        $selectedTask = $taskList[$index]

        Remove-TaskAndCleanGit -Name $selectedTask.Name

        Write-Host ""
        Read-Host "Press Enter to continue"
        Write-Host ""
        Write-Host ""
    }
}
else {
    # Command line mode

    if ([string]::IsNullOrEmpty($TaskName)) {
        Write-Host "ERROR: -TaskName is required when using -Action" -ForegroundColor Red
        Write-Host "Usage: .\manage-tasks.ps1 -Action <list|delete> -TaskName <name>" -ForegroundColor Yellow
        exit 1
    }

    switch ($Action.ToLower()) {
        "list" {
            Show-AllTasks | Out-Null
        }
        "delete" {
            Remove-TaskAndCleanGit -Name $TaskName
        }
        default {
            Write-Host "ERROR: Unknown action: $Action" -ForegroundColor Red
            Write-Host "Valid actions: list, delete" -ForegroundColor Yellow
            exit 1
        }
    }
}
