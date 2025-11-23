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
        Write-Log "Creating .gitignore in SAFE MODE (track core files only)" "WARNING"

        $gitignoreContent = @"
# Git Auto Sync v3.1 - Auto-generated (SAFE MODE)
# Default: Track core script files and documentation only

# Ignore everything first
*
*/

# === Always Ignore (Both Modes) ===
.git/
.vscode/
.idea/
node_modules/
__pycache__/
temp/
*.log
*.tmp
*.bak

# ============================================
# Core Files (Automatically Tracked)
# ============================================

# Keep .gitignore itself
!.gitignore

# ============================================
# Git Auto Sync System Files (DO NOT TRACK)
# ============================================
# .sync.lock is a temporary lock file created during sync
# It should NEVER be tracked by Git
.sync.lock

# Track all PowerShell scripts
!*.ps1

# Track all batch files
!*.bat

# Track all VBS scripts
!*.vbs

# Track all documentation
!*.md

# ============================================
# TODO: Add MORE files/folders if needed
# ============================================
# Examples:
# !my-project/
# !my-project/**
# !src/
# !src/**
"@
        Write-Log "[OK] SAFE MODE: Core scripts and docs will be tracked" "INFO"
        Write-Log "[OK] Tracked: *.ps1, *.bat, *.vbs, *.md" "SUCCESS"
    } else {
        Write-Log "Creating .gitignore in CONVENIENT MODE (track most files)" "INFO"

        $gitignoreContent = @"
# Git Auto Sync v3.1 - Auto-generated (CONVENIENT MODE)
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

# === Temporary Directories ===
temp/
tmp/

# === System Directories ===
System Volume Information/
`$RECYCLE.BIN/

# === Logs ===
*.log
logs/

# Keep .gitignore itself
!.gitignore

# ============================================
# Git Auto Sync System Files (DO NOT TRACK)
# ============================================
# .sync.lock is a temporary lock file created during sync
# It should NEVER be tracked by Git
.sync.lock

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

# ============================================
# Process Mutex Functions (Prevent Multiple Instances)
# ============================================

# FIXED: Atomic test-and-set lock (prevents race condition)
function Test-AndSet-SyncLock {
    param([string]$RepoPath)

    # IMPORTANT: Lock file is in repo root, NOT in .git folder
    # This allows locking even before Git initialization
    $lockFile = Join-Path $RepoPath ".sync.lock"
    $currentPID = $PID

    # Try to create lock file atomically (fails if exists)
    try {
        # FileMode.CreateNew: creates file ONLY if it doesn't exist (atomic)
        # FileShare.None: exclusive lock, no other process can access
        $fileStream = [System.IO.File]::Open(
            $lockFile,
            [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write,
            [System.IO.FileShare]::None
        )

        try {
            $writer = [System.IO.StreamWriter]::new($fileStream)
            $writer.WriteLine($currentPID)
            $writer.Flush()
            Write-Log "Sync lock created (PID: $currentPID)" "SUCCESS"
            return $true  # Successfully acquired lock
        } finally {
            if ($writer) { $writer.Close() }
            if ($fileStream) { $fileStream.Close() }
        }

    } catch [System.IO.IOException] {
        # Lock file already exists, check if process is still running
        Write-Log "Lock file exists, checking if process is alive..." "INFO"

        if (Test-Path $lockFile) {
            try {
                $lockedPID = Get-Content $lockFile -ErrorAction Stop

                # Check if process exists
                $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

                if ($process) {
                    # Verify it's a git-auto-push process
                    $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID" -ErrorAction SilentlyContinue).CommandLine
                    if ($cmdLine -like "*git-auto-push*") {
                        Write-Log "Another sync process (PID: $lockedPID) is already running" "WARNING"
                        return $false  # Lock is held by another process
                    }
                }

                # Process doesn't exist, remove stale lock and retry ONCE
                Write-Log "Removing stale lock file (PID: $lockedPID)" "INFO"
                Remove-Item $lockFile -Force -ErrorAction SilentlyContinue
                Start-Sleep -Milliseconds 100

                # Retry once (recursive call)
                return Test-AndSet-SyncLock -RepoPath $RepoPath

            } catch {
                Write-Log "Failed to read lock file: $_" "WARNING"
                return $false
            }
        }

        return $false
    }
    catch {
        Write-Log "Unexpected error acquiring lock: $_" "ERROR"
        return $false
    }
}

# Remove sync lock
function Remove-SyncLock {
    param([string]$RepoPath)

    # IMPORTANT: Lock file is in repo root, NOT in .git folder
    $lockFile = Join-Path $RepoPath ".sync.lock"

    if (Test-Path $lockFile) {
        try {
            Remove-Item $lockFile -Force -ErrorAction Stop
            Write-Log "Sync lock removed" "INFO"
        } catch {
            Write-Log "Failed to remove sync lock: $_" "WARNING"
        }
    }
}

# ============================================
# End of Mutex Functions
# ============================================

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
    Write-Log "========================================" "INFO"
    Write-Log "Git Auto Sync v3.2-ATOMIC-LOCK 🔒" "SUCCESS"
    Write-Log "Lock Mechanism: FIXED (Race Condition)" "SUCCESS"
    if ($SafeMode) {
        Write-Log "[SAFE] SAFE MODE ENABLED" "WARNING"
    }
    Write-Log "========================================" "INFO"

    # ============================================
    # Process Mutex Check (Prevent Multiple Instances)
    # ============================================
    # FIXED: Atomic test-and-set (prevents race condition)
    if (-not (Test-AndSet-SyncLock -RepoPath $RepoPath)) {
        Write-Log "Exiting: Another sync process is already running for this repository" "WARNING"
        exit 0
    }

    # Lock acquired successfully, continue
    Write-Log "Lock acquired, starting sync process..." "SUCCESS"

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
    Remove-SyncLock -RepoPath $RepoPath
    exit 1
}
finally {
    # Ensure lock is always removed
    Remove-SyncLock -RepoPath $RepoPath
}
