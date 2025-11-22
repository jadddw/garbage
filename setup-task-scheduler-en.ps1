# ============================================
# Create Windows Task Scheduler
# ============================================
# Function: Automatically create scheduled task for Git sync
# Usage: Run this script as Administrator
# ============================================

param(
    [Parameter(Mandatory=$true)]
    [string]$RepoPath,

    [Parameter(Mandatory=$false)]
    [string]$Branch = "main",

    [Parameter(Mandatory=$false)]
    [string]$TaskName = "Git-Auto-Sync",

    [Parameter(Mandatory=$false)]
    [int]$PushIntervalMinutes = 30,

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
