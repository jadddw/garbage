# ============================================
# Create Windows Task Scheduler
# ============================================
# Function: Automatically create scheduled task for Git sync
# Usage: Run this script as Administrator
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
    [switch]$SafeMode  # Safe mode: default ignore all files
)

# Check administrator privileges
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "ERROR: This script requires administrator privileges" -ForegroundColor Red
    Write-Host "Please right-click and select 'Run as Administrator'" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Git Auto Sync - Task Scheduler Setup" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# ============================================
# Interactive Configuration Mode
# ============================================
# If RepoPath is not provided, enter interactive mode
if ([string]::IsNullOrEmpty($RepoPath)) {
    Write-Host "🔧 Interactive Configuration Mode" -ForegroundColor Cyan
    Write-Host ""

    # Step 1: Repository Path
    Write-Host "Step 1: Repository Path" -ForegroundColor Yellow
    Write-Host "Enter the directory you want to sync (e.g., D:\Projects\MyApp)" -ForegroundColor Gray
    do {
        $RepoPath = Read-Host "Repository Path"
        if ([string]::IsNullOrEmpty($RepoPath)) {
            Write-Host "ERROR: Repository path cannot be empty!" -ForegroundColor Red
        } elseif (-not (Test-Path $RepoPath)) {
            Write-Host "ERROR: Path does not exist: $RepoPath" -ForegroundColor Red
            $RepoPath = ""
        }
    } while ([string]::IsNullOrEmpty($RepoPath))

    Write-Host "✓ Repository: $RepoPath" -ForegroundColor Green
    Write-Host ""

    # Step 2: Branch Name
    Write-Host "Step 2: Branch Name" -ForegroundColor Yellow
    Write-Host "Enter the Git branch name (will be created if doesn't exist)" -ForegroundColor Gray
    $defaultBranch = Split-Path -Leaf $RepoPath
    $Branch = Read-Host "Branch Name (default: $defaultBranch)"
    if ([string]::IsNullOrEmpty($Branch)) {
        $Branch = $defaultBranch
    }
    Write-Host "✓ Branch: $Branch (will be created as orphan branch if new)" -ForegroundColor Green
    Write-Host ""

    # Step 3: Task Name
    Write-Host "Step 3: Task Name" -ForegroundColor Yellow
    Write-Host "Enter a name for this scheduled task" -ForegroundColor Gray
    $defaultTaskName = "Git-Auto-Sync-$Branch"
    $TaskName = Read-Host "Task Name (default: $defaultTaskName)"
    if ([string]::IsNullOrEmpty($TaskName)) {
        $TaskName = $defaultTaskName
    }
    Write-Host "✓ Task Name: $TaskName" -ForegroundColor Green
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
    Write-Host "✓ Sync Interval: $PushIntervalMinutes minutes" -ForegroundColor Green
    Write-Host ""

    # Step 5: Safe Mode
    Write-Host "Step 5: Safe Mode" -ForegroundColor Yellow
    Write-Host "  [CONV] Convenient Mode: Track most files, auto-ignore sensitive files (.env, secrets, etc.)" -ForegroundColor Cyan
    Write-Host "  [SAFE] Safe Mode: Ignore all files by default, you manually add files to track" -ForegroundColor Yellow
    $safeModeInput = Read-Host "Enable Safe Mode? (Y/N, default: N)"
    if ($safeModeInput -eq 'Y' -or $safeModeInput -eq 'y') {
        $SafeMode = $true
        Write-Host "✓ Safe Mode: ENABLED" -ForegroundColor Yellow
    } else {
        Write-Host "✓ Convenient Mode: ENABLED" -ForegroundColor Cyan
    }
    Write-Host ""
    Write-Host "================================" -ForegroundColor Cyan
}

# If parameters provided but incomplete, show error
if (-not [string]::IsNullOrEmpty($RepoPath)) {
    # User provided RepoPath via command line, check if other required params are provided
    if ([string]::IsNullOrEmpty($Branch)) {
        Write-Host "ERROR: When using command line parameters, -Branch is required!" -ForegroundColor Red
        Write-Host "Usage: .\setup-task-scheduler-en.ps1 -RepoPath '...' -Branch '...' -PushIntervalMinutes N" -ForegroundColor Yellow
        Write-Host "Or run without parameters to use interactive mode" -ForegroundColor Yellow
        pause
        exit 1
    }
    if ($PushIntervalMinutes -le 0) {
        Write-Host "ERROR: When using command line parameters, -PushIntervalMinutes must be greater than 0!" -ForegroundColor Red
        Write-Host "Usage: .\setup-task-scheduler-en.ps1 -RepoPath '...' -Branch '...' -PushIntervalMinutes N" -ForegroundColor Yellow
        Write-Host "Or run without parameters to use interactive mode" -ForegroundColor Yellow
        pause
        exit 1
    }
    if ([string]::IsNullOrEmpty($TaskName)) {
        $TaskName = "Git-Auto-Sync-$Branch"  # Only TaskName can auto-generate
    }
}

# Get current script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$autoSyncScript = Join-Path $scriptDir "git-auto-push-en.ps1"

# Check if script exists
if (-not (Test-Path $autoSyncScript)) {
    Write-Host "ERROR: Cannot find git-auto-push-en.ps1" -ForegroundColor Red
    Write-Host "Please ensure all script files are in the same directory" -ForegroundColor Yellow
    pause
    exit 1
}

# Check repository path
if (-not (Test-Path $RepoPath)) {
    Write-Host "ERROR: Repository path does not exist: $RepoPath" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "Configuration:" -ForegroundColor Green
Write-Host "  Repository: $RepoPath" -ForegroundColor White
Write-Host "  Branch: $Branch" -ForegroundColor White
Write-Host "  Task Name: $TaskName" -ForegroundColor White
Write-Host "  Push Interval: $PushIntervalMinutes minutes" -ForegroundColor White
if ($SafeMode) {
    Write-Host "  [SAFE] Safe Mode: ENABLED (default ignore all files)" -ForegroundColor Yellow
} else {
    Write-Host "  [CONV] Convenient Mode: Track most files (ignore sensitive files)" -ForegroundColor Cyan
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
}
catch {
    # Ignore errors
}

# Create task action
$scriptArguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$autoSyncScript`" -RepoPath `"$RepoPath`" -Branch `"$Branch`" -PushIntervalMinutes $PushIntervalMinutes -AutoInit"
if ($SafeMode) {
    $scriptArguments += " -SafeMode"
}
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument $scriptArguments

# Create trigger (run every specified minutes)
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes $PushIntervalMinutes)

# Create settings
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -RunOnlyIfNetworkAvailable

# Create principal (current user)
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -RunLevel Highest

# Register task
try {
    Register-ScheduledTask `
        -TaskName $TaskName `
        -Action $action `
        -Trigger $trigger `
        -Settings $settings `
        -Principal $principal `
        -Description "Auto sync Git repository: $RepoPath (Branch: $Branch)" `
        -Force | Out-Null

    Write-Host ""
    Write-Host "================================" -ForegroundColor Green
    Write-Host "Task Created Successfully!" -ForegroundColor Green
    Write-Host "================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Task will push changes every $PushIntervalMinutes minutes" -ForegroundColor Cyan
    Write-Host "You can manage this task in Task Scheduler" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Management Commands:" -ForegroundColor Yellow
    Write-Host "  View task:   Get-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  Start task:  Start-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  Stop task:   Stop-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host "  Delete task: Unregister-ScheduledTask -TaskName '$TaskName'" -ForegroundColor White
    Write-Host ""

    # Ask if user wants to test
    $test = Read-Host "Do you want to test run now? (Y/N)"
    if ($test -eq 'Y' -or $test -eq 'y') {
        Write-Host "Running test..." -ForegroundColor Cyan
        Start-ScheduledTask -TaskName $TaskName
        Write-Host "Test task started, please check logs for confirmation" -ForegroundColor Green
    }
}
catch {
    Write-Host ""
    Write-Host "ERROR: Task creation failed" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    pause
    exit 1
}

Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Gray
pause
