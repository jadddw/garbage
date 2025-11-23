# ============================================
# Git Auto Sync - Error-Safe Task Setup
# Version: v3.2-ATOMIC-LOCK (2025-11-23)
# ============================================
# Enhanced with automatic cleanup on failure
# If ANY step fails, task will be deleted automatically
# ============================================

param(
    [Parameter(Mandatory=$false)]
    [string]$RepoPath = "",

    [Parameter(Mandatory=$false)]
    [string]$Branch = "",

    [Parameter(Mandatory=$false)]
    [string]$TaskName = "",

    [Parameter(Mandatory=$false)]
    [int]$PushIntervalMinutes = 0,

    [Parameter(Mandatory=$false)]
    [switch]$SafeMode
)

# ============================================
# Error Handling Function
# ============================================
function Handle-Error {
    param(
        [string]$Step,
        [string]$ErrorMessage,
        [string]$TaskName
    )

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Red
    Write-Host " ERROR: Setup Failed" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "Failed at step: $Step" -ForegroundColor Yellow
    Write-Host "Error message: $ErrorMessage" -ForegroundColor Red
    Write-Host ""

    # Try to delete task if it was created
    if (-not [string]::IsNullOrEmpty($TaskName)) {
        Write-Host "Cleaning up..." -ForegroundColor Yellow
        $existingTask = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
        if ($existingTask) {
            try {
                Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
                Write-Host "[OK] Task '$TaskName' deleted (cleanup)" -ForegroundColor Green
            } catch {
                Write-Host "[X] Could not delete task '$TaskName'" -ForegroundColor Red
                Write-Host "  Please delete manually: Unregister-ScheduledTask -TaskName '$TaskName'" -ForegroundColor Gray
            }
        }
    }

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host " Troubleshooting" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host ""

    # Provide specific advice based on error
    switch -Wildcard ($ErrorMessage) {
        "*path*not*exist*" {
            Write-Host "Suggestion:" -ForegroundColor Cyan
            Write-Host "  - Check if the directory path is correct" -ForegroundColor White
            Write-Host "  - Make sure the directory exists" -ForegroundColor White
        }
        "*permission*" {
            Write-Host "Suggestion:" -ForegroundColor Cyan
            Write-Host "  - Run PowerShell as Administrator" -ForegroundColor White
            Write-Host "  - Check folder permissions" -ForegroundColor White
        }
        "*network*" {
            Write-Host "Suggestion:" -ForegroundColor Cyan
            Write-Host "  - Check your internet connection" -ForegroundColor White
            Write-Host "  - Check Git proxy settings" -ForegroundColor White
        }
        default {
            Write-Host "Suggestion:" -ForegroundColor Cyan
            Write-Host "  - Review the error message above" -ForegroundColor White
            Write-Host "  - Try running the command manually to diagnose" -ForegroundColor White
        }
    }

    Write-Host ""
    pause
    exit 1
}

# Check administrator privileges
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Handle-Error -Step "Administrator Check" -ErrorMessage "This script requires administrator privileges" -TaskName ""
}

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Git Auto Sync - Task Scheduler Setup" -ForegroundColor Cyan
Write-Host "Version: v3.2-ATOMIC-LOCK" -ForegroundColor Gray
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# ============================================
# Interactive Configuration Mode
# ============================================
if ([string]::IsNullOrEmpty($RepoPath)) {
    Write-Host "[Interactive Configuration Mode]" -ForegroundColor Cyan
    Write-Host ""

    # Step 1: Repository Path
    Write-Host "Step 1: Repository Path" -ForegroundColor Yellow
    Write-Host "Enter the directory you want to sync (e.g., D:\Projects\MyApp)" -ForegroundColor Gray
    do {
        $RepoPath = Read-Host "Repository Path"
        $RepoPath = $RepoPath.Trim()  # Remove trailing spaces!

        if ([string]::IsNullOrEmpty($RepoPath)) {
            Write-Host "ERROR: Repository path cannot be empty!" -ForegroundColor Red
        } elseif (-not (Test-Path $RepoPath)) {
            Write-Host "ERROR: Path does not exist: $RepoPath" -ForegroundColor Red
            $RepoPath = ""
        }
    } while ([string]::IsNullOrEmpty($RepoPath))

    Write-Host "[OK] Repository: $RepoPath" -ForegroundColor Green
    Write-Host ""

    # Step 2: Branch Name
    Write-Host "Step 2: Branch Name" -ForegroundColor Yellow
    Write-Host "Enter the Git branch name (will be created if doesn't exist)" -ForegroundColor Gray
    $defaultBranch = Split-Path -Leaf $RepoPath
    $Branch = Read-Host "Branch Name (default: $defaultBranch)"
    $Branch = $Branch.Trim()  # Remove trailing spaces!
    if ([string]::IsNullOrEmpty($Branch)) {
        $Branch = $defaultBranch
    }
    Write-Host "[OK] Branch: $Branch" -ForegroundColor Green
    Write-Host ""

    # Step 3: Task Name
    Write-Host "Step 3: Task Name" -ForegroundColor Yellow
    Write-Host "Enter a name for this scheduled task" -ForegroundColor Gray
    $defaultTaskName = "Git-Auto-Sync-$Branch"
    $TaskName = Read-Host "Task Name (default: $defaultTaskName)"
    $TaskName = $TaskName.Trim()  # Remove trailing spaces!
    if ([string]::IsNullOrEmpty($TaskName)) {
        $TaskName = $defaultTaskName
    }
    Write-Host "[OK] Task Name: $TaskName" -ForegroundColor Green
    Write-Host ""

    # Step 4: Sync Interval
    Write-Host "Step 4: Sync Interval" -ForegroundColor Yellow
    Write-Host "How often should changes be pushed? (in minutes)" -ForegroundColor Gray
    do {
        $intervalInput = Read-Host "Push Interval (default: 30 minutes)"
        if ([string]::IsNullOrEmpty($intervalInput)) {
            $PushIntervalMinutes = 30
        } else {
            try {
                $PushIntervalMinutes = [int]$intervalInput
                if ($PushIntervalMinutes -le 0) {
                    Write-Host "ERROR: Interval must be greater than 0" -ForegroundColor Red
                    $PushIntervalMinutes = 0
                }
            } catch {
                Write-Host "ERROR: Invalid number" -ForegroundColor Red
                $PushIntervalMinutes = 0
            }
        }
    } while ($PushIntervalMinutes -le 0)
    Write-Host "[OK] Sync Interval: $PushIntervalMinutes minutes" -ForegroundColor Green
    Write-Host ""

    # Step 5: Safe Mode
    Write-Host "Step 5: Safe Mode" -ForegroundColor Yellow
    Write-Host "  [CONV] Convenient Mode: Track most files, auto-ignore sensitive files" -ForegroundColor Cyan
    Write-Host "  [SAFE] Safe Mode: Ignore all files by default, manually add files" -ForegroundColor Yellow
    $safeModeInput = Read-Host "Enable Safe Mode? (Y/N, default: N)"
    if ($safeModeInput -eq 'Y' -or $safeModeInput -eq 'y') {
        $SafeMode = $true
        Write-Host "[OK] Safe Mode: ENABLED" -ForegroundColor Yellow
    } else {
        Write-Host "[OK] Convenient Mode: ENABLED" -ForegroundColor Cyan
    }
    Write-Host ""
    Write-Host "================================" -ForegroundColor Cyan
}

# Validate command-line parameters
if (-not [string]::IsNullOrEmpty($RepoPath)) {
    $RepoPath = $RepoPath.Trim()  # Remove trailing spaces!
    $Branch = $Branch.Trim()
    $TaskName = $TaskName.Trim()

    if ([string]::IsNullOrEmpty($Branch)) {
        Handle-Error -Step "Parameter Validation" -ErrorMessage "-Branch parameter is required" -TaskName ""
    }
    if ($PushIntervalMinutes -le 0) {
        Handle-Error -Step "Parameter Validation" -ErrorMessage "-PushIntervalMinutes must be greater than 0" -TaskName ""
    }
    if ([string]::IsNullOrEmpty($TaskName)) {
        $TaskName = "Git-Auto-Sync-$Branch"
    }
}

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$autoSyncScript = Join-Path $scriptDir "git-auto-push-en.ps1"
$vbsLauncher = Join-Path $scriptDir "silent-launcher.vbs"

# Check if scripts exist
if (-not (Test-Path $autoSyncScript)) {
    Handle-Error -Step "Script Check" -ErrorMessage "Cannot find git-auto-push-en.ps1 in $scriptDir" -TaskName ""
}

if (-not (Test-Path $vbsLauncher)) {
    Handle-Error -Step "Script Check" -ErrorMessage "Cannot find silent-launcher.vbs in $scriptDir" -TaskName ""
}

# Check repository path
if (-not (Test-Path $RepoPath)) {
    Handle-Error -Step "Repository Check" -ErrorMessage "Repository path does not exist: $RepoPath" -TaskName ""
}

Write-Host "Configuration:" -ForegroundColor Green
Write-Host "  Repository: $RepoPath" -ForegroundColor White
Write-Host "  Branch: $Branch" -ForegroundColor White
Write-Host "  Task Name: $TaskName" -ForegroundColor White
Write-Host "  Push Interval: $PushIntervalMinutes minutes" -ForegroundColor White
if ($SafeMode) {
    Write-Host "  [SAFE] Safe Mode: ENABLED" -ForegroundColor Yellow
} else {
    Write-Host "  [CONV] Convenient Mode: ENABLED" -ForegroundColor Cyan
}
Write-Host ""

# Delete existing task if present
try {
    $existingTask = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Write-Host "Detected existing task, deleting..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
        Write-Host "Old task deleted" -ForegroundColor Green
    }
} catch {
    Handle-Error -Step "Delete Existing Task" -ErrorMessage $_.Exception.Message -TaskName $TaskName
}

# Create task action (using VBS for 100% silent)
try {
    Write-Host ""
    Write-Host "[1/4] Creating task action..." -ForegroundColor Yellow

    # IMPORTANT: Use -OnceOnly to prevent process accumulation
    # Task Scheduler will trigger the script repeatedly, but each execution should exit after one sync
    $scriptArguments = "`"$autoSyncScript`" -RepoPath `"$RepoPath`" -Branch `"$Branch`" -PushIntervalMinutes 0 -AutoInit -OnceOnly"
    if ($SafeMode) {
        $scriptArguments += " -SafeMode"
    }

    $vbsArguments = "`"$vbsLauncher`" $scriptArguments"
    $action = New-ScheduledTaskAction -Execute "wscript.exe" -Argument $vbsArguments

    Write-Host "      [OK] Action created" -ForegroundColor Green
} catch {
    Handle-Error -Step "Create Task Action" -ErrorMessage $_.Exception.Message -TaskName $TaskName
}

# Create trigger
try {
    Write-Host "[2/4] Creating trigger..." -ForegroundColor Yellow

    # RepetitionDuration: Use a large but valid value (10000 days ≈ 27 years)
    # Cannot use [TimeSpan]::MaxValue as it exceeds XML schema limits
    $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes $PushIntervalMinutes) -RepetitionDuration (New-TimeSpan -Days 10000)

    Write-Host "      [OK] Trigger created" -ForegroundColor Green
} catch {
    Handle-Error -Step "Create Task Trigger" -ErrorMessage $_.Exception.Message -TaskName $TaskName
}

# Create settings
try {
    Write-Host "[3/4] Creating settings..." -ForegroundColor Yellow

    $settings = New-ScheduledTaskSettingsSet `
        -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries `
        -StartWhenAvailable `
        -RunOnlyIfNetworkAvailable

    $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -RunLevel Highest

    Write-Host "      [OK] Settings created" -ForegroundColor Green
} catch {
    Handle-Error -Step "Create Task Settings" -ErrorMessage $_.Exception.Message -TaskName $TaskName
}

# Register task (final step)
try {
    Write-Host "[4/4] Registering task..." -ForegroundColor Yellow

    Register-ScheduledTask `
        -TaskName $TaskName `
        -Action $action `
        -Trigger $trigger `
        -Settings $settings `
        -Principal $principal `
        -Description "Auto sync Git repository: $RepoPath (Branch: $Branch)" `
        -Force | Out-Null

    Write-Host "      [OK] Task registered" -ForegroundColor Green
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host " Success!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Task created: $TaskName" -ForegroundColor Cyan
    Write-Host "Push interval: $PushIntervalMinutes minutes" -ForegroundColor Cyan
    Write-Host "Launch method: VBS (100% silent)" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Management Commands:" -ForegroundColor Yellow
    Write-Host "  View:   Get-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  Start:  Start-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  Stop:   Stop-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  Delete: .\manage-tasks.ps1" -ForegroundColor White
    Write-Host ""

    # Ask if user wants to test
    $test = Read-Host "Test run now? (Y/N)"
    if ($test -eq 'Y' -or $test -eq 'y') {
        Write-Host "Starting test..." -ForegroundColor Cyan
        try {
            Start-ScheduledTask -TaskName $TaskName
            Write-Host "[OK] Test started successfully" -ForegroundColor Green
            Write-Host ""
            Write-Host "The task is now running in background (completely silent)" -ForegroundColor Cyan
            Write-Host "Check your repository in a few minutes to verify sync" -ForegroundColor Cyan
        } catch {
            Write-Host "[X] Test failed: $($_.Exception.Message)" -ForegroundColor Red
            Write-Host ""
            Write-Host "Don't worry, the task is created successfully" -ForegroundColor Yellow
            Write-Host "It will run automatically at the scheduled time" -ForegroundColor Yellow
        }
    }

} catch {
    Handle-Error -Step "Register Task" -ErrorMessage $_.Exception.Message -TaskName $TaskName
}

Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Gray
pause
