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

# Version identifier
$SCRIPT_VERSION = "v3.2-ATOMIC-LOCK-2025-11-23"

# Setup logging
$LogFile = Join-Path $PSScriptRoot "manage-tasks-DEBUG.log"
function Write-Log {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] $Message"

    # Write to file
    Add-Content -Path $LogFile -Value $logMessage -Encoding UTF8

    # Write to console with color
    Write-Host $Message -ForegroundColor $Color
}

# Initialize log file
"" | Out-File -FilePath $LogFile -Encoding UTF8
Write-Log "=== Git Auto Sync Manager Started ===" "Cyan"
Write-Log "Version: $SCRIPT_VERSION" "Gray"
Write-Log "Log file: $LogFile" "Gray"
Write-Log "" "White"

# Show loading indicator
Write-Host "Loading Git Auto Sync Manager... [$SCRIPT_VERSION]" -ForegroundColor Gray
Write-Host "Debug log: $LogFile" -ForegroundColor DarkGray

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
    Clear-Host  # Clear screen for better UX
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

    # Get interval from Task Scheduler trigger (real interval)
    # NOT from script parameter (which is 0 with -OnceOnly design)
    $trigger = $task.Triggers[0]
    if ($trigger.Repetition.Interval) {
        # Parse interval like "PT1M" (1 minute) or "PT30M" (30 minutes)
        if ($trigger.Repetition.Interval -match 'PT(\d+)M') {
            $interval = $matches[1]
        } else {
            $interval = "Unknown"
        }
    } else {
        # Fallback to script parameter if no repetition
        if ($arguments -match '-PushIntervalMinutes\s+(\d+)') {
            $interval = $matches[1]
        } else {
            $interval = "Unknown"
        }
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
    # Suppress all accidental output
    $ErrorActionPreference = 'SilentlyContinue'

    Write-Host "Current Git Auto-Sync Tasks:" -ForegroundColor Yellow
    Write-Host "Scanning..." -ForegroundColor Gray

    # Optimized: Direct query instead of filtering all tasks
    $tasks = @(Get-ScheduledTask -TaskName "Git-Auto-Sync*" -ErrorAction SilentlyContinue)

    Write-Host "" # Clear "Scanning..." line

    if ($tasks.Count -eq 0) {
        Write-Host "  No tasks found" -ForegroundColor Gray
        # Return empty array explicitly
        $result = @()
        return $result
    }

    # Optimized: Use ArrayList for better performance
    $result = [System.Collections.ArrayList]@()
    $index = 1

    foreach ($task in $tasks) {
        $info = Get-TaskInfo -Name $task.TaskName

        # Very strict check
        if ($info -ne $null -and
            $info -is [hashtable] -and
            $info['Name'] -and
            $info['Name'] -ne '' -and
            $info['Name'] -ne $false) {

            # Optimized: ArrayList.Add is faster than array +=
            [void]$result.Add($info)

            $stateColor = if ($info.State -eq 'Running') { 'Green' } elseif ($info.State -eq 'Ready') { 'Cyan' } else { 'Gray' }

            Write-Host "[$index] $($info.Name)" -ForegroundColor White
            Write-Host "    Repository: $($info.RepoPath)" -ForegroundColor Gray
            Write-Host "    Branch: $($info.Branch)" -ForegroundColor Gray
            Write-Host "    Interval: $($info.Interval) min" -ForegroundColor Gray
            Write-Host "    Status: $($info.State)" -ForegroundColor $stateColor
            Write-Host ""

            $index++
        }
    }

    # Return result as array
    return $result.ToArray()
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
    Write-Host "  [OK] Delete the scheduled task" -ForegroundColor White
    Write-Host "  [OK] Stop automatic syncing" -ForegroundColor White
    Write-Host "  [OK] Remove .git folder (convert to normal folder)" -ForegroundColor White
    Write-Host "  [X] Your files will be kept (only .git removed)" -ForegroundColor Cyan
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
        Write-Host "[1/4] Removing scheduled task..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $Name -Confirm:$false
        Write-Host "      [OK] Task deleted" -ForegroundColor Green

        # Step 2: Kill related processes using lock file (precise targeting)
        Write-Host "[2/4] Checking for running processes..." -ForegroundColor Yellow
        # IMPORTANT: Lock file is in repo root, NOT in .git folder
        $lockFile = Join-Path $repoPath ".sync.lock"
        $killedCount = 0

        if (Test-Path $lockFile) {
            try {
                # Read PID from lock file
                $lockedPID = Get-Content $lockFile -ErrorAction Stop
                Write-Host "      Lock file found: PID $lockedPID" -ForegroundColor Gray

                # Verify process exists
                $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

                if ($process) {
                    # Verify it's a git-auto-push process
                    $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID" -ErrorAction SilentlyContinue).CommandLine

                    if ($cmdLine -like "*git-auto-push*") {
                        # Double-check: verify the process is for THIS repository
                        if ($cmdLine -like "*$repoPath*") {
                            Stop-Process -Id $lockedPID -Force -ErrorAction Stop
                            Write-Host "      [OK] Killed sync process (PID: $lockedPID)" -ForegroundColor Green
                            $killedCount++
                        } else {
                            Write-Host "      Warning: Process PID $lockedPID is not for this repository" -ForegroundColor Yellow
                        }
                    }
                }

                # Lock file will be removed with .git folder
            } catch {
                # Lock file will be removed with .git folder anyway
            }
        }

        if ($killedCount -eq 0) {
            Write-Host "      No related processes found" -ForegroundColor Gray
        } else {
            Write-Host "      [OK] Killed $killedCount process(es)" -ForegroundColor Green
        }

        # Step 3: Remove .git folder
        $gitCleaned = $false
        if (Test-Path $gitPath) {
            Write-Host "[3/4] Removing .git folder..." -ForegroundColor Yellow
            Remove-Item -Path $gitPath -Recurse -Force -ErrorAction Stop
            Write-Host "      [OK] .git folder removed" -ForegroundColor Green
            Write-Host "      [OK] Freed: $gitSizeMB MB" -ForegroundColor Green
            $gitCleaned = $true
        } else {
            Write-Host "[3/4] No .git folder found (skipped)" -ForegroundColor Gray
        }

        # Step 4: Remove .gitignore file (auto-generated by sync system)
        $gitignorePath = Join-Path $repoPath ".gitignore"
        if (Test-Path $gitignorePath) {
            Write-Host "[4/4] Removing .gitignore file..." -ForegroundColor Yellow
            Remove-Item -Path $gitignorePath -Force -ErrorAction Stop
            Write-Host "      [OK] .gitignore removed" -ForegroundColor Green
        } else {
            Write-Host "[4/4] No .gitignore file found (skipped)" -ForegroundColor Gray
        }

        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host " Deletion Complete!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "  [OK] Scheduled task deleted" -ForegroundColor Green
        if ($killedCount -gt 0) {
            Write-Host "  [OK] Killed $killedCount running process(es)" -ForegroundColor Green
        }
        if ($gitCleaned) {
            Write-Host "  [OK] .git folder removed" -ForegroundColor Green
        }
        Write-Host "  [OK] .gitignore removed" -ForegroundColor Green
        Write-Host "  [OK] Directory converted to normal folder" -ForegroundColor Green
        Write-Host "  [OK] Your files are safe (kept)" -ForegroundColor Green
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

function Toggle-TaskState {
    param([string]$Name)

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host " Toggle Task State" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""

    $info = Get-TaskInfo -Name $Name
    if (-not $info) {
        Write-Host "ERROR: Task not found: $Name" -ForegroundColor Red
        return $false
    }

    # Display operation target for user verification
    Write-Host "Operation Target:" -ForegroundColor Yellow
    Write-Host "  Task Name: $($info.Name)" -ForegroundColor White
    Write-Host "  Repository: $($info.RepoPath)" -ForegroundColor White
    Write-Host "  Branch: $($info.Branch)" -ForegroundColor White
    Write-Host "  Current Status: $($info.State)" -ForegroundColor Cyan
    Write-Host ""

    $repoPath = $info.RepoPath

    # Validate repository path
    if ([string]::IsNullOrWhiteSpace($repoPath) -or $repoPath -eq "Unknown") {
        Write-Host "ERROR: Cannot determine repository path for this task" -ForegroundColor Red
        Write-Host "Task may be misconfigured" -ForegroundColor Red
        return $false
    }

    try {
        if ($info.State -eq 'Disabled') {
            # Enable the task - but first check for zombie processes
            Write-Host "Action: Enable task '$Name'" -ForegroundColor Yellow
            Write-Host "Will enable syncing for: $repoPath" -ForegroundColor Gray
            Write-Host ""

            # Clean up any zombie locks/processes before enabling
            # IMPORTANT: Lock file is in repo root, NOT in .git folder
            $lockFile = Join-Path $repoPath ".sync.lock"
            if (Test-Path $lockFile) {
                Write-Host "[!] Found stale lock file, cleaning up..." -ForegroundColor Yellow
                try {
                    $lockedPID = Get-Content $lockFile -ErrorAction Stop
                    $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

                    if ($process) {
                        Write-Host "Terminating zombie process (PID: $lockedPID)..." -ForegroundColor Yellow
                        Stop-Process -Id $lockedPID -Force -ErrorAction Stop
                        Write-Host "[OK] Zombie process terminated" -ForegroundColor Green
                    }

                    Remove-Item $lockFile -Force
                    Write-Host "[OK] Stale lock file removed" -ForegroundColor Green
                } catch {
                    Write-Host "[!] Could not clean lock file: $_" -ForegroundColor Yellow
                    Write-Host "You may need to manually delete: $lockFile" -ForegroundColor Yellow
                }
                Write-Host ""
            }

            Enable-ScheduledTask -TaskName $Name | Out-Null
            Write-Host "[OK] Task '$Name' enabled" -ForegroundColor Green

            # Ask if user wants to start immediately
            $startNow = Read-Host "Start task immediately? (Y/N)"
            if ($startNow -eq 'Y' -or $startNow -eq 'y') {
                Start-ScheduledTask -TaskName $Name
                Write-Host "[OK] Task '$Name' started (running in background)" -ForegroundColor Green
                Write-Host "Syncing repository: $repoPath" -ForegroundColor Gray
            } else {
                Write-Host "Task will run at next scheduled time" -ForegroundColor Gray
            }

        } else {
            # Disable the task
            Write-Log "Action: Disable task '$Name' and stop processes" "Yellow"
            Write-Log "Will stop syncing for: $repoPath" "Gray"
            Write-Log "" "White"
            Write-Log "=== DEBUG LOG START ===" "Cyan"

            # Stop task if running
            Write-Log "[STEP 1] Checking task state..." "Cyan"
            Write-Log "  Task State: $($info.State)" "Gray"
            if ($info.State -eq 'Running') {
                Write-Log "  -> Task is Running, stopping it..." "Gray"
                Stop-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue
                Write-Log "  -> [OK] Stop-ScheduledTask executed" "Green"
            } else {
                Write-Log "  -> Task is NOT Running, skip Stop-ScheduledTask" "Gray"
            }

            # Disable task
            Write-Log "[STEP 2] Disabling task..." "Cyan"
            Disable-ScheduledTask -TaskName $Name | Out-Null
            Write-Log "  -> [OK] Disable-ScheduledTask executed" "Green"

            # Verify task is disabled
            $verifyTask = Get-ScheduledTask -TaskName $Name
            Write-Log "  -> Verified State: $($verifyTask.State)" "Gray"

            # Kill related processes using lock file (precise targeting)
            Write-Log "[STEP 3] Looking for background processes..." "Cyan"
            # IMPORTANT: Lock file is in repo root, NOT in .git folder
            $lockFile = Join-Path $repoPath ".sync.lock"
            Write-Log "  Lock file path: $lockFile" "Gray"
            $killedCount = 0

            # Validate repository path exists
            Write-Log "[STEP 4] Checking repository path..." "Cyan"
            Write-Log "  Repository: $repoPath" "Gray"
            if (-not (Test-Path $repoPath)) {
                Write-Log "  -> ERROR: Repository path NOT found!" "Red"
                Write-Log "  -> Cannot verify process lock" "Red"
            } else {
                Write-Log "  -> [OK] Repository exists" "Green"

                Write-Log "[STEP 5] Checking lock file..." "Cyan"
                if (Test-Path $lockFile) {
                    Write-Log "  -> [FOUND] Lock file exists!" "Yellow"

                    try {
                        # Read PID from lock file
                        $lockedPID = Get-Content $lockFile -ErrorAction Stop
                        Write-Log "  -> Lock file content (PID): $lockedPID" "Gray"

                        # Verify process exists
                        Write-Log "[STEP 6] Checking if process exists..." "Cyan"
                        $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

                        if ($process) {
                            Write-Log "  -> [FOUND] Process exists! Name: $($process.Name), ID: $($process.Id)" "Yellow"

                            # Verify it's a git-auto-push process
                            Write-Log "[STEP 7] Verifying process command line..." "Cyan"
                            $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID" -ErrorAction SilentlyContinue).CommandLine
                            Write-Log "  -> Command line: $cmdLine" "Gray"

                            if ($cmdLine -like "*git-auto-push*") {
                                Write-Log "  -> [OK] This is a git-auto-push process" "Green"

                                # Triple-check: verify the process is for THIS specific task's repository
                                Write-Log "[STEP 8] Verifying repository match..." "Cyan"
                                Write-Log "  -> Expected repo: $repoPath" "Gray"
                                if ($cmdLine -like "*$repoPath*") {
                                    Write-Log "  -> [MATCH] Process is for THIS repository" "Green"

                                    # Try Stop-Process first
                                    Write-Log "[STEP 9] Attempting to kill process..." "Cyan"
                                    $processKilled = $false
                                    try {
                                        Write-Log "  -> Trying Stop-Process -Id $lockedPID -Force" "Gray"
                                        Stop-Process -Id $lockedPID -Force -ErrorAction Stop
                                        Start-Sleep -Milliseconds 500

                                        # Verify process is gone
                                        $stillAlive = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue
                                        if (-not $stillAlive) {
                                            $processKilled = $true
                                            Write-Log "  -> [SUCCESS] Process killed with Stop-Process" "Green"
                                            $killedCount++
                                        } else {
                                            Write-Log "  -> [FAIL] Process still alive after Stop-Process!" "Red"
                                        }
                                    } catch {
                                        Write-Log "  -> [EXCEPTION] Stop-Process failed: $_" "Red"
                                    }

                                    if (-not $processKilled) {
                                        Write-Log "  -> Trying WMIC method..." "Yellow"

                                        try {
                                            Write-Log "  -> Executing: wmic process where ProcessId=$lockedPID delete" "Gray"
                                            $wmicResult = & wmic process where "ProcessId=$lockedPID" delete 2>&1
                                            Write-Log "  -> WMIC output: $wmicResult" "Gray"
                                            Write-Log "  -> WMIC exit code: $LASTEXITCODE" "Gray"

                                            Start-Sleep -Milliseconds 500
                                            $stillAlive = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue
                                            if (-not $stillAlive) {
                                                $processKilled = $true
                                                Write-Log "  -> [SUCCESS] Process killed with WMIC" "Green"
                                                $killedCount++
                                            } else {
                                                Write-Log "  -> [FAIL] Process still alive after WMIC!" "Red"
                                            }
                                        } catch {
                                            Write-Log "  -> [EXCEPTION] WMIC failed: $_" "Red"
                                        }
                                    }

                                    if (-not $processKilled) {
                                        Write-Log "" "Red"
                                        Write-Log "======================================" "Red"
                                        Write-Log " FAILED TO KILL PROCESS!" "Red"
                                        Write-Log "======================================" "Red"
                                        Write-Log "Process PID $lockedPID is still running" "Red"
                                        Write-Log "Manual steps required:" "Yellow"
                                        Write-Log "  1. Open Task Manager (Ctrl+Shift+Esc)" "White"
                                        Write-Log "  2. Find PowerShell process (PID: $lockedPID)" "White"
                                        Write-Log "  3. Right-click -> End Task" "White"
                                        Write-Log "  4. Or run as admin: taskkill /F /PID $lockedPID" "White"
                                        Write-Log "" "Red"
                                    }
                                } else {
                                    Write-Log "  -> [MISMATCH] Process is NOT for this repository!" "Red"
                                    Write-Log "  -> Expected: $repoPath" "Gray"
                                    Write-Log "  -> Got: $cmdLine" "Gray"
                                    Write-Log "  -> NOT killing process!" "Red"
                                }
                            } else {
                                Write-Log "  -> [SKIP] Lock file contains non-sync process (PID: $lockedPID)" "Gray"
                            }
                        } else {
                            Write-Log "  -> [STALE] Process PID $lockedPID no longer exists" "Gray"
                        }

                        # Clean up lock file
                        Write-Log "[STEP 10] Cleaning up lock file..." "Cyan"
                        if (Test-Path $lockFile) {
                            Remove-Item $lockFile -Force -ErrorAction Stop
                            Write-Log "  -> [OK] Lock file deleted" "Green"
                        } else {
                            Write-Log "  -> Lock file already gone" "Gray"
                        }

                    } catch {
                        Write-Log "  -> [EXCEPTION] Failed to process lock file: $_" "Red"
                        Write-Log "  -> Attempting to clean up anyway..." "Yellow"
                        Remove-Item $lockFile -Force -ErrorAction SilentlyContinue
                    }
                } else {
                    Write-Log "  -> [NOT FOUND] No lock file exists" "Gray"
                }
            }

            # ADDITIONAL: Search for ALL git-auto-push processes related to this repository
            # This catches zombie processes that bypassed the lock mechanism
            Write-Log "[STEP 11] Searching for ALL processes related to this repository..." "Cyan"
            Write-Log "  -> Scanning all git-auto-push processes..." "Gray"

            $allProcesses = Get-CimInstance Win32_Process | Where-Object {
                $_.CommandLine -like '*git-auto-push*'
            }

            if ($allProcesses) {
                Write-Log "  -> Found $($allProcesses.Count) total git-auto-push process(es)" "Gray"
                $matchingProcesses = @()

                foreach ($proc in $allProcesses) {
                    if ($proc.CommandLine -like "*$repoPath*") {
                        $matchingProcesses += $proc
                    }
                }

                if ($matchingProcesses.Count -gt 0) {
                    Write-Log "  -> [FOUND] $($matchingProcesses.Count) process(es) for this repository!" "Yellow"

                    foreach ($proc in $matchingProcesses) {
                        Write-Log "  -> Killing PID $($proc.ProcessId)..." "Yellow"
                        try {
                            Stop-Process -Id $proc.ProcessId -Force -ErrorAction Stop
                            Write-Log "     [OK] Killed PID $($proc.ProcessId)" "Green"
                            $killedCount++
                        } catch {
                            Write-Log "     [X] Failed to kill PID $($proc.ProcessId): $_" "Red"
                        }
                    }

                    Write-Log "  -> Total processes killed: $killedCount" "Green"
                } else {
                    Write-Log "  -> [OK] No matching processes found" "Green"
                }
            } else {
                Write-Log "  -> [OK] No git-auto-push processes running" "Green"
            }

            Write-Log "=== DEBUG LOG END ===" "Cyan"
            Write-Log "" "White"

            if ($killedCount -eq 0) {
                Write-Log "[RESULT] No running processes found" "Gray"
            } else {
                Write-Log "[RESULT] Stopped $killedCount process(es)" "Green"
            }
        }

        Write-Host ""
        Write-Host "Operation completed successfully" -ForegroundColor Green
        return $true

    } catch {
        Write-Host ""
        Write-Host "ERROR: Operation failed" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        return $false
    }
}

# ============================================
# Main Menu
# ============================================

if ([string]::IsNullOrEmpty($Action)) {
    # Interactive mode

    while ($true) {
        Clear-Host  # Clear screen between operations
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host "  Git Auto Sync - Task Manager" -ForegroundColor Cyan
        Write-Host "  Version: $SCRIPT_VERSION" -ForegroundColor Gray
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host ""

        $taskList = Show-AllTasks

        # Safety check: Filter out any invalid entries (belt-and-suspenders approach)
        $taskList = @($taskList | Where-Object {
            $_ -ne $null -and
            $_ -is [hashtable] -and
            $_['Name'] -and
            $_['Name'] -ne '' -and
            $_['Name'] -ne $false
        })

        if ($taskList.Count -eq 0) {
            Write-Host "No tasks to manage" -ForegroundColor Gray
            Write-Host ""
            Read-Host "Press Enter to exit"
            exit 0
        }

        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host "Actions:" -ForegroundColor Yellow
        Write-Host "  Enter number (1-$($taskList.Count)) -> Toggle Enable/Disable" -ForegroundColor White
        Write-Host "  [D number] -> Delete task and clean Git" -ForegroundColor White
        Write-Host "  [Q] -> Quit" -ForegroundColor White
        Write-Host ""

        $action = Read-Host "Select action"

        if ($action -eq 'Q' -or $action -eq 'q' -or $action -eq '') {
            Write-Host "Goodbye!" -ForegroundColor Gray
            exit 0
        }

        # Check if delete action (D number)
        if ($action -match '^[Dd]\s*(\d+)$') {
            $taskIndex = $matches[1]
            try {
                $index = [int]$taskIndex - 1
                if ($index -lt 0 -or $index -ge $taskList.Count) {
                    Write-Host "Invalid task number" -ForegroundColor Red
                    Write-Host ""
                    continue
                }
            } catch {
                Write-Host "Invalid input" -ForegroundColor Red
                Write-Host ""
                continue
            }

            $selectedTask = $taskList[$index]
            Remove-TaskAndCleanGit -Name $selectedTask.Name

            Write-Host ""
            Write-Host "Returning to menu in 3 seconds..." -ForegroundColor Gray
            Start-Sleep -Seconds 3
            continue
        }

        # Check if toggle action (just number)
        try {
            $index = [int]$action - 1
            if ($index -lt 0 -or $index -ge $taskList.Count) {
                Write-Host "Invalid task number. Enter 1-$($taskList.Count)" -ForegroundColor Red
                Write-Host ""
                continue
            }

            $selectedTask = $taskList[$index]
            Toggle-TaskState -Name $selectedTask.Name

            Write-Host ""
            Write-Host "Returning to menu in 2 seconds..." -ForegroundColor Gray
            Start-Sleep -Seconds 2
        } catch {
            Write-Host "Invalid input. Use number (1-$($taskList.Count)), 'D number' to delete, or 'Q' to quit." -ForegroundColor Red
            Write-Host ""
            continue
        }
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
