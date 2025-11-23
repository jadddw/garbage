# ============================================
# Git Auto Sync - Cleanup Check Script
# ============================================

$ErrorActionPreference = 'SilentlyContinue'

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host " Checking for Residual Tasks" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Expected tasks (should exist)
$expectedTasks = @(
    "Git-Auto-Sync-012",
    "Git-Auto-Sync-Deployment"
)

# Deleted tasks (should NOT exist)
$deletedTasks = @(
    "Git-Auto-Sync-CloudMusic",
    "Git-Auto-Sync-Kivy-Env"
)

# Directories of deleted tasks
$deletedDirs = @{
    "Git-Auto-Sync-CloudMusic" = "D:\CloudMusic"
    "Git-Auto-Sync-Kivy-Env" = "C:\Users\ddw27\Desktop\kivy_env"
}

# Get all Git-Auto-Sync tasks
$allTasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

Write-Host "[1] Checking Task Scheduler..." -ForegroundColor Yellow
Write-Host ""

$hasIssues = $false

# Check for unexpected tasks
foreach ($task in $allTasks) {
    $taskName = $task.TaskName

    if ($expectedTasks -contains $taskName) {
        Write-Host "  [OK] $taskName - Expected task" -ForegroundColor Green
    }
    elseif ($deletedTasks -contains $taskName) {
        Write-Host "  [!] $taskName - RESIDUAL TASK FOUND!" -ForegroundColor Red
        Write-Host "      Problem: This task should have been deleted" -ForegroundColor Red
        Write-Host "      Solution: Run this command:" -ForegroundColor Yellow
        Write-Host "      Unregister-ScheduledTask -TaskName '$taskName' -Confirm:`$false" -ForegroundColor White
        Write-Host ""
        $hasIssues = $true
    }
    else {
        Write-Host "  [?] $taskName - Unknown task" -ForegroundColor Magenta
        Write-Host "      This task is not in the expected list" -ForegroundColor Magenta
        Write-Host ""
    }
}

Write-Host ""
Write-Host "[2] Checking Deleted Task Directories..." -ForegroundColor Yellow
Write-Host ""

foreach ($taskName in $deletedTasks) {
    $dirPath = $deletedDirs[$taskName]

    Write-Host "  [$taskName]" -ForegroundColor Cyan
    Write-Host "    Directory: $dirPath"

    if (-not (Test-Path $dirPath)) {
        Write-Host "    Status: Directory does not exist (OK)" -ForegroundColor Green
        Write-Host ""
        continue
    }

    # Check if it's a Git repository
    Push-Location $dirPath
    $gitStatus = git status 2>&1
    $isGitRepo = $LASTEXITCODE -eq 0
    Pop-Location

    if ($isGitRepo) {
        Push-Location $dirPath
        $branch = git branch --show-current 2>$null
        $remote = git remote get-url origin 2>$null
        Pop-Location

        Write-Host "    Status: Still a Git repository!" -ForegroundColor Yellow
        Write-Host "    Branch: $branch" -ForegroundColor Gray
        Write-Host "    Remote: $remote" -ForegroundColor Gray
        Write-Host ""
        Write-Host "    [INFO] The directory is still a Git repository." -ForegroundColor Cyan
        Write-Host "    [INFO] The scheduled task is deleted, so no automatic sync." -ForegroundColor Cyan
        Write-Host ""
        Write-Host "    Options:" -ForegroundColor Yellow
        Write-Host "      A) Keep it: If you want to manually manage this Git repo" -ForegroundColor White
        Write-Host "      B) Remove .git: If you want to convert back to normal folder" -ForegroundColor White
        Write-Host "         Command: Remove-Item -Recurse -Force '$dirPath\.git'" -ForegroundColor Gray
        Write-Host ""

        $hasIssues = $true
    } else {
        Write-Host "    Status: Not a Git repository (OK)" -ForegroundColor Green
        Write-Host ""
    }
}

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan

if (-not $hasIssues) {
    Write-Host " Result: CLEAN - No issues found!" -ForegroundColor Green
    Write-Host " Tasks 2 and 4 deleted successfully" -ForegroundColor Green
} else {
    Write-Host " Result: Issues Found - See above" -ForegroundColor Yellow
}

Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Summary
Write-Host "Current Active Tasks:" -ForegroundColor Cyan
Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'} | Select-Object TaskName, State | Format-Table -AutoSize
