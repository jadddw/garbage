# ============================================
# Git Auto Sync - First-Time Setup Checker
# ============================================

$ErrorActionPreference = 'Continue'

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Git Auto Sync - Environment Check" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$issues = @()
$warnings = @()

# Check 1: Git installation
Write-Host "[1] Checking Git installation..." -ForegroundColor Yellow
try {
    $gitVersion = git --version 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "    OK: $gitVersion" -ForegroundColor Green
    } else {
        Write-Host "    ERROR: Git is NOT installed!" -ForegroundColor Red
        $issues += "Git not installed"
    }
} catch {
    Write-Host "    ERROR: Git is NOT installed!" -ForegroundColor Red
    $issues += "Git not installed"
}
Write-Host ""

# Check 2: Git user configuration
Write-Host "[2] Checking Git user configuration..." -ForegroundColor Yellow
$gitUserName = git config --global user.name 2>$null
$gitUserEmail = git config --global user.email 2>$null

if ([string]::IsNullOrEmpty($gitUserName)) {
    Write-Host "    ERROR: Git user.name is NOT configured!" -ForegroundColor Red
    $issues += "Git user.name not configured"
} else {
    Write-Host "    OK: user.name = $gitUserName" -ForegroundColor Green
}

if ([string]::IsNullOrEmpty($gitUserEmail)) {
    Write-Host "    ERROR: Git user.email is NOT configured!" -ForegroundColor Red
    $issues += "Git user.email not configured"
} else {
    Write-Host "    OK: user.email = $gitUserEmail" -ForegroundColor Green
}
Write-Host ""

# Check 3: Repository URL
Write-Host "[3] Checking repository URL..." -ForegroundColor Yellow
$scriptPath = Join-Path $PSScriptRoot "git-auto-push-en.ps1"
if (Test-Path $scriptPath) {
    $scriptContent = Get-Content $scriptPath -Raw
    if ($scriptContent -match 'RemoteUrl\s*=\s*"([^"]+)"') {
        $repoUrl = $matches[1]
        if ($repoUrl -like "*jadddw/garbage.git*") {
            Write-Host "    WARNING: Still using DEFAULT repository!" -ForegroundColor Red
            Write-Host "             $repoUrl" -ForegroundColor Gray
            Write-Host "             You MUST change this to YOUR OWN repo!" -ForegroundColor Red
            $issues += "Repository URL not changed (still using default)"
        } else {
            Write-Host "    OK: $repoUrl" -ForegroundColor Green
        }
    }
}
Write-Host ""

# Check 4: GitHub connectivity
Write-Host "[4] Checking GitHub connectivity..." -ForegroundColor Yellow
try {
    $testResult = Test-NetConnection -ComputerName github.com -Port 443 -WarningAction SilentlyContinue -ErrorAction Stop
    if ($testResult.TcpTestSucceeded) {
        Write-Host "    OK: Can connect to github.com:443" -ForegroundColor Green
    } else {
        Write-Host "    WARNING: Cannot connect to github.com" -ForegroundColor Yellow
        $warnings += "Cannot connect to GitHub (may need proxy)"
    }
} catch {
    Write-Host "    WARNING: Network test failed" -ForegroundColor Yellow
    $warnings += "Network test failed (OK if using proxy)"
}
Write-Host ""

# Check 5: Git proxy
Write-Host "[5] Checking Git proxy..." -ForegroundColor Yellow
$httpProxy = git config --global http.proxy 2>$null
$httpsProxy = git config --global https.proxy 2>$null

if ([string]::IsNullOrEmpty($httpProxy) -and [string]::IsNullOrEmpty($httpsProxy)) {
    Write-Host "    INFO: No proxy configured (OK if not in China)" -ForegroundColor Cyan
} else {
    Write-Host "    OK: Proxy configured" -ForegroundColor Green
    if (![string]::IsNullOrEmpty($httpProxy)) {
        Write-Host "         http.proxy = $httpProxy" -ForegroundColor Gray
    }
}
Write-Host ""

# Check 6: GitHub authentication
Write-Host "[6] Checking GitHub authentication..." -ForegroundColor Yellow
$credHelper = git config --global credential.helper 2>$null
if ([string]::IsNullOrEmpty($credHelper)) {
    Write-Host "    WARNING: No credential helper configured" -ForegroundColor Yellow
    Write-Host "             You may need to enter token on first push" -ForegroundColor Gray
    $warnings += "No credential helper (will need token on first push)"
} else {
    Write-Host "    OK: credential.helper = $credHelper" -ForegroundColor Green
}
Write-Host ""

# Check 7: Administrator
Write-Host "[7] Checking administrator privileges..." -ForegroundColor Yellow
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($isAdmin) {
    Write-Host "    OK: Running as Administrator" -ForegroundColor Green
} else {
    Write-Host "    WARNING: NOT running as Administrator" -ForegroundColor Yellow
    Write-Host "             You need admin rights to create tasks" -ForegroundColor Gray
    $warnings += "Not running as admin (needed for task creation)"
}
Write-Host ""

# Summary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

if ($issues.Count -eq 0 -and $warnings.Count -eq 0) {
    Write-Host "SUCCESS: All checks passed!" -ForegroundColor Green
    Write-Host "You are ready to use Git Auto Sync!" -ForegroundColor Green
} else {
    if ($issues.Count -gt 0) {
        Write-Host "CRITICAL ISSUES ($($issues.Count)):" -ForegroundColor Red
        $issues | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
        Write-Host ""
    }
    if ($warnings.Count -gt 0) {
        Write-Host "WARNINGS ($($warnings.Count)):" -ForegroundColor Yellow
        $warnings | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
        Write-Host ""
    }
    Write-Host "Please fix issues before continuing." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
