# ============================================
# Git Auto Push Script (PowerShell Version)
# ============================================
# Function: Automatically detect file changes and push to Git repository
# Usage: .\git-auto-push-en.ps1 -RepoPath "C:\path\to\repo" -Branch "main"
# ============================================

param(
    [Parameter(Mandatory=$true)]
    [string]$RepoPath,

    [Parameter(Mandatory=$true)]
    [string]$Branch,

    [Parameter(Mandatory=$true)]
    [int]$PushIntervalMinutes,    # Push interval (minutes)

    [Parameter(Mandatory=$false)]
    [switch]$OnceOnly,  # Execute once only, no loop

    [Parameter(Mandatory=$false)]
    [string]$RemoteUrl = "https://github.com/jadddw/garbage.git",  # Remote repository URL

    [Parameter(Mandatory=$false)]
    [switch]$AutoInit,  # Auto-initialize git repository if not exists

    [Parameter(Mandatory=$false)]
    [switch]$SafeMode  # Safe mode: default ignore all, user manually adds files to track
)

# Set UTF-8 encoding
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# Logging function
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "ERROR" { "Red" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        default { "White" }
    }
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

# Initialize Git repository
function Initialize-GitRepo {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        Write-Log "Path does not exist: $Path" "ERROR"
        return $false
    }

    Push-Location $Path
    try {
        Write-Log "Initializing Git repository in: $Path" "INFO"
        git init
        if ($LASTEXITCODE -ne 0) {
            Write-Log "git init failed" "ERROR"
            return $false
        }
        Write-Log "Git repository initialized successfully" "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Error initializing Git repository: $_" "ERROR"
        return $false
    }
    finally {
        Pop-Location
    }
}

# Set remote origin
function Set-RemoteOrigin {
    param(
        [string]$Path,
        [string]$RemoteUrl
    )

    Push-Location $Path
    try {
        # Check if remote origin exists
        $existingRemote = git remote get-url origin 2>$null

        if ($LASTEXITCODE -eq 0) {
            if ($existingRemote -eq $RemoteUrl) {
                Write-Log "Remote origin already set to: $RemoteUrl" "INFO"
                return $true
            } else {
                Write-Log "WARNING: Remote origin is set to different URL: $existingRemote" "WARNING"
                Write-Log "Expected: $RemoteUrl" "WARNING"
                Write-Log "Updating remote origin..." "INFO"
                git remote set-url origin $RemoteUrl
            }
        } else {
            Write-Log "Adding remote origin: $RemoteUrl" "INFO"
            git remote add origin $RemoteUrl
        }

        if ($LASTEXITCODE -ne 0) {
            Write-Log "Failed to set remote origin" "ERROR"
            return $false
        }

        Write-Log "Remote origin configured successfully" "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Error setting remote origin: $_" "ERROR"
        return $false
    }
    finally {
        Pop-Location
    }
}

# Create orphan branch (independent branch with no history)
function Initialize-OrphanBranch {
    param(
        [string]$Path,
        [string]$BranchName
    )

    Push-Location $Path
    try {
        # Check current branch
        $currentBranch = git branch --show-current 2>$null

        if ($currentBranch -eq $BranchName) {
            Write-Log "Already on branch: $BranchName" "INFO"
            return $true
        }

        # Check if branch exists
        $branchExists = git show-ref --verify --quiet "refs/heads/$BranchName"
        if ($LASTEXITCODE -eq 0) {
            Write-Log "Branch '$BranchName' already exists, switching to it" "INFO"
            git checkout $BranchName
        } else {
            Write-Log "Creating orphan branch: $BranchName" "INFO"
            git checkout --orphan $BranchName

            if ($LASTEXITCODE -ne 0) {
                Write-Log "Failed to create orphan branch" "ERROR"
                return $false
            }

            # Clear staging area
            git rm -rf . 2>$null | Out-Null

            Write-Log "Orphan branch created successfully" "SUCCESS"
        }

        return $true
    }
    catch {
        Write-Log "Error creating orphan branch: $_" "ERROR"
        return $false
    }
    finally {
        Pop-Location
    }
}

# Initialize .gitignore for directory isolation
function Initialize-GitIgnore {
    param(
        [string]$Path,
        [bool]$UseSafeMode = $false
    )

    $gitignorePath = Join-Path $Path ".gitignore"

    # If .gitignore already exists, don't overwrite
    if (Test-Path $gitignorePath) {
        Write-Log ".gitignore already exists, skipping" "INFO"
        return $true
    }

    if ($UseSafeMode) {
        Write-Log "Creating .gitignore in SAFE MODE (default ignore all)" "WARNING"

        $gitignoreContent = @"
# Git Auto Sync v3.0 - Auto-generated (SAFE MODE)
# Default: Ignore all files (SAFE)
# You must manually specify what to track

# Ignore everything
*
*/

# Common directories to ignore
.vscode/
.idea/
node_modules/
__pycache__/
.git/

# Keep .gitignore itself
!.gitignore

# ============================================
# TODO: Add files/folders you want to TRACK
# ============================================
# Examples:
# !my-project/
# !my-project/**
# !*.md
# !src/
# !src/**
"@
        Write-Log "[!] SAFE MODE: All files ignored by default" "WARNING"
        Write-Log "[!] You MUST edit .gitignore to specify what to track!" "WARNING"
    } else {
        Write-Log "Creating .gitignore in CONVENIENT MODE (track most files)" "INFO"

        $gitignoreContent = @"
# Git Auto Sync v3.0 - Auto-generated (CONVENIENT MODE)
# Default: Track all files except sensitive/temporary files

# === Sensitive Files (SECURITY) ===
*.env
.env.*
*.key
*.pem
*.p12
*.pfx
*.cer
*.crt
*_rsa
*_dsa
*_ecdsa
*_ed25519
secrets.*
config.secret.*
credentials.*
token.*
*.credentials

# === System Files ===
.DS_Store
Thumbs.db
desktop.ini
~$*
*.tmp
*.temp
*.swp
*.bak
nul

# === IDE and Editor Files ===
.vscode/
.idea/
*.sublime-*
*.code-workspace

# === Build and Dependencies ===
node_modules/
__pycache__/
*.pyc
*.pyo
.pytest_cache/
dist/
build/
*.egg-info/

# === Version Control ===
.git/
.svn/
.hg/

# === System Directories ===
System Volume Information/
`$RECYCLE.BIN/

# === Logs ===
*.log
logs/

# Keep .gitignore itself
!.gitignore

# ============================================
# TODO: Add additional files/folders to ignore
# ============================================
"@
        Write-Log "[OK] CONVENIENT MODE: Most files will be tracked" "INFO"
        Write-Log "[OK] Sensitive files (.env, *.key, etc.) are automatically ignored" "SUCCESS"
    }

    try {
        [System.IO.File]::WriteAllText($gitignorePath, $gitignoreContent, [System.Text.UTF8Encoding]::new($false))
        Write-Log ".gitignore created successfully" "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Error creating .gitignore: $_" "ERROR"
        return $false
    }
}

# Check Git repository
function Test-GitRepo {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        Write-Log "Path does not exist: $Path" "ERROR"
        return $false
    }

    Push-Location $Path
    try {
        $gitStatus = git status 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log "Not a valid Git repository: $Path" "ERROR"
            return $false
        }
        return $true
    }
    finally {
        Pop-Location
    }
}

# Check if existing repository and confirm with user
function Confirm-ExistingRepo {
    param(
        [string]$Path,
        [string]$TargetBranch
    )

    if (-not (Test-GitRepo -Path $Path)) {
        return $true  # Not a repo, safe to proceed
    }

    Write-Host ""
    Write-Host "================================" -ForegroundColor Yellow
    Write-Host "[!] EXISTING GIT REPOSITORY DETECTED" -ForegroundColor Yellow
    Write-Host "================================" -ForegroundColor Yellow

    Push-Location $Path
    try {
        # Get current branch
        $currentBranch = git branch --show-current 2>$null
        if ([string]::IsNullOrEmpty($currentBranch)) {
            $currentBranch = "(detached HEAD)"
        }

        # Get remote URL
        $remoteUrl = git remote get-url origin 2>$null
        if ([string]::IsNullOrEmpty($remoteUrl)) {
            $remoteUrl = "(no remote configured)"
        }

n        # If already on the target branch, auto-proceed (fix for background task issue)
        if ($currentBranch -eq $TargetBranch) {
            Write-Log "Already on target branch '$TargetBranch', proceeding automatically" "INFO"
            return $true
        }
        # Show repository info
        Write-Host ""
        Write-Host "Repository Information:" -ForegroundColor Cyan
        Write-Host "  Path: $Path" -ForegroundColor White
        Write-Host "  Current Branch: $currentBranch" -ForegroundColor White
        Write-Host "  Remote URL: $remoteUrl" -ForegroundColor White
        Write-Host "  Target Branch: $TargetBranch" -ForegroundColor White
        Write-Host ""

        # Check if target branch exists
        $branchExists = git show-ref --verify --quiet "refs/heads/$TargetBranch"
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] Target branch '$TargetBranch' already exists" -ForegroundColor Green
            Write-Host "  Script will use the existing branch" -ForegroundColor Gray
        } else {
            Write-Host "[!] Target branch '$TargetBranch' does NOT exist" -ForegroundColor Yellow
            Write-Host "  Script will create a NEW ORPHAN branch (independent history)" -ForegroundColor Gray
            Write-Host "  This will NOT affect your existing branches" -ForegroundColor Gray
        }

        Write-Host ""
        Write-Host "[!] IMPORTANT:" -ForegroundColor Yellow
        Write-Host "  - Auto-sync will switch to branch '$TargetBranch'" -ForegroundColor Yellow
        Write-Host "  - Your working directory will be affected" -ForegroundColor Yellow
        Write-Host "  - Consider backing up your work before continuing" -ForegroundColor Yellow
        Write-Host ""

        # Ask for confirmation
        $response = Read-Host "Do you want to continue? (Y/N)"

        if ($response -eq 'Y' -or $response -eq 'y') {
            Write-Log "User confirmed to proceed with existing repository" "INFO"
            return $true
        } else {
            Write-Log "User cancelled auto-initialization" "WARNING"
            return $false
        }
    }
    finally {
        Pop-Location
    }
}

# Commit and push
function Invoke-GitCommitAndPush {
    param(
        [string]$Path,
        [string]$Branch
    )

    Push-Location $Path
    try {
        # Get changed files count
        $changedFiles = git status --short | Measure-Object | Select-Object -ExpandProperty Count

        if ($changedFiles -eq 0) {
            Write-Log "No file changes, skipping commit" "INFO"
            return $false
        }

        Write-Log "Detected $changedFiles file changes" "INFO"

        # Add all changes
        git add -A
        if ($LASTEXITCODE -ne 0) {
            Write-Log "git add failed" "ERROR"
            return $false
        }

        # Generate commit message
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $commitMessage = "Auto-save - $changedFiles files ($timestamp)"

        # Commit
        git commit -m $commitMessage
        if ($LASTEXITCODE -ne 0) {
            Write-Log "git commit failed" "ERROR"
            return $false
        }

        Write-Log "Commit successful: $commitMessage" "SUCCESS"

        # Push
        Write-Log "Pushing to remote repository..." "INFO"
        git push origin $Branch

        if ($LASTEXITCODE -eq 0) {
            Write-Log "Push successful!" "SUCCESS"
            return $true
        } else {
            Write-Log "Push failed, please check network or permissions" "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "Operation error: $_" "ERROR"
        return $false
    }
    finally {
        Pop-Location
    }
}

# Main loop
function Start-AutoSync {
    param(
        [string]$Path,
        [string]$Branch,
        [int]$PushInterval,
        [bool]$Once
    )

    Write-Log "================================" "INFO"
    Write-Log "Git Auto Sync Started" "SUCCESS"
    Write-Log "Repository path: $Path" "INFO"
    Write-Log "Branch: $Branch" "INFO"
    Write-Log "Push interval: $PushInterval minutes" "INFO"
    Write-Log "================================" "INFO"

    # Error tracking for cooldown mechanism
    $consecutiveFailures = 0
    $maxFailuresBeforeCooldown = 5
    $cooldownMultiplier = 3
    $lastSuccessTime = Get-Date

    while ($true) {
        try {
            Write-Log "Attempting to commit and push..." "INFO"

            # Directly try to commit and push (git will handle if there are no changes)
            $pushResult = Invoke-GitCommitAndPush -Path $Path -Branch $Branch

            if ($pushResult) {
                Write-Log "Push successful, waiting $PushInterval minutes for next sync..." "SUCCESS"
                $consecutiveFailures = 0  # Reset failure counter on success
                $lastSuccessTime = Get-Date
            } else {
                Write-Log "No changes to push, waiting $PushInterval minutes..." "INFO"
                $consecutiveFailures++

                # Check if we need to activate cooldown
                if ($consecutiveFailures -ge $maxFailuresBeforeCooldown) {
                    $cooldownMinutes = $PushInterval * $cooldownMultiplier
                    Write-Log "[!] Consecutive failures: $consecutiveFailures" "WARNING"
                    Write-Log "[!] Activating cooldown mechanism: waiting $cooldownMinutes minutes instead of $PushInterval" "WARNING"

                    $timeSinceLastSuccess = (Get-Date) - $lastSuccessTime
                    Write-Log "Time since last successful push: $([math]::Round($timeSinceLastSuccess.TotalHours, 1)) hours" "WARNING"

                    if ($Once) {
                        Write-Log "Single execution mode, script ending" "INFO"
                        break
                    }

                    Start-Sleep -Seconds ($cooldownMinutes * 60)
                    $consecutiveFailures = 0  # Reset after cooldown
                    continue
                }
            }

            if ($Once) {
                Write-Log "Single execution mode, script ending" "INFO"
                break
            }

            # Wait for push interval
            Start-Sleep -Seconds ($PushInterval * 60)

        }
        catch {
            Write-Log "Error occurred: $_" "ERROR"
            $consecutiveFailures++

            if ($consecutiveFailures -ge $maxFailuresBeforeCooldown) {
                $cooldownMinutes = $PushInterval * $cooldownMultiplier
                Write-Log "[!] Error cooldown activated: waiting $cooldownMinutes minutes" "WARNING"
                Start-Sleep -Seconds ($cooldownMinutes * 60)
                $consecutiveFailures = 0
            } else {
                Start-Sleep -Seconds ($PushInterval * 60)
            }
        }
    }
}

# Main program entry
try {
    Write-Log "================================" "INFO"
    Write-Log "Git Auto Sync v3.0 Initializing" "INFO"
    if ($SafeMode) {
        Write-Log "[SAFE] SAFE MODE ENABLED" "WARNING"
    }
    Write-Log "================================" "INFO"

    # Check if Git repository exists
    $isGitRepo = Test-GitRepo -Path $RepoPath

    if (-not $isGitRepo) {
        if ($AutoInit) {
            Write-Log "Not a Git repository, auto-initialization enabled" "WARNING"
            Write-Log "Initializing Git repository..." "INFO"

            # Step 1: Initialize Git repository
            if (-not (Initialize-GitRepo -Path $RepoPath)) {
                Write-Log "Failed to initialize Git repository, script exiting" "ERROR"
                exit 1
            }

            # Step 2: Set remote origin
            if (-not (Set-RemoteOrigin -Path $RepoPath -RemoteUrl $RemoteUrl)) {
                Write-Log "Failed to set remote origin, script exiting" "ERROR"
                exit 1
            }

            # Step 3: Create orphan branch
            if (-not (Initialize-OrphanBranch -Path $RepoPath -BranchName $Branch)) {
                Write-Log "Failed to create orphan branch, script exiting" "ERROR"
                exit 1
            }

            # Step 4: Create .gitignore
            if (-not (Initialize-GitIgnore -Path $RepoPath -UseSafeMode $SafeMode)) {
                Write-Log "Failed to create .gitignore" "WARNING"
                # Not fatal, continue
            }

            Write-Log "Git repository initialization completed successfully!" "SUCCESS"
        } else {
            Write-Log "Not a Git repository and auto-initialization is disabled" "ERROR"
            Write-Log "Use -AutoInit parameter to enable automatic initialization" "ERROR"
            exit 1
        }
    } else {
        Write-Log "Git repository detected" "SUCCESS"

        # NEW: Confirm with user before proceeding with existing repo
#         if ($AutoInit) {
#             if (-not (Confirm-ExistingRepo -Path $RepoPath -TargetBranch $Branch)) {
#                 Write-Log "User cancelled operation" "WARNING"
#                 exit 0
#             }
#         }

        # Ensure remote origin is set correctly
        if (-not (Set-RemoteOrigin -Path $RepoPath -RemoteUrl $RemoteUrl)) {
            Write-Log "Failed to verify/set remote origin" "WARNING"
            # Not fatal, continue
        }

        # Ensure we're on the correct branch
        if (-not (Initialize-OrphanBranch -Path $RepoPath -BranchName $Branch)) {
            Write-Log "Failed to switch to branch: $Branch" "ERROR"
            exit 1
        }

        # Ensure .gitignore exists (even for existing repos)
        $gitignorePath = Join-Path $RepoPath ".gitignore"
        if (-not (Test-Path $gitignorePath)) {
            Write-Log ".gitignore not found, creating..." "INFO"
            if (-not (Initialize-GitIgnore -Path $RepoPath -UseSafeMode $SafeMode)) {
                Write-Log "Failed to create .gitignore" "WARNING"
                # Not fatal, continue
            }
        } else {
            Write-Log ".gitignore already exists" "INFO"
        }
    }

    # Start auto sync
    Start-AutoSync -Path $RepoPath -Branch $Branch -PushInterval $PushIntervalMinutes -Once $OnceOnly

}
catch {
    Write-Log "Script execution failed: $_" "ERROR"
    exit 1
}
