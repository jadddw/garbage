# Kill residual Git auto-sync processes
# Keep only the Deployment task process

$ErrorActionPreference = 'Stop'

Write-Host ""
Write-Host "========================================" -ForegroundColor Red
Write-Host " Kill Residual Git Auto-Sync Processes" -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Red
Write-Host ""

# Processes to keep
$pathsToKeep = @(
    "C:/Users/ddw27/Desktop/Claude-Git-Auto-Sync-Windows"  # Deployment task
)

$processes = Get-Process powershell -ErrorAction SilentlyContinue

if (-not $processes) {
    Write-Host "No PowerShell processes found" -ForegroundColor Gray
    exit 0
}

$processesToKill = @()
$processesToKeep = @()

foreach ($proc in $processes) {
    try {
        $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($proc.Id)").CommandLine

        if ($cmdLine -like "*git-auto-push*") {
            $keep = $false

            # Check if this is a process we want to keep
            foreach ($keepPath in $pathsToKeep) {
                if ($cmdLine -like "*$keepPath*") {
                    $keep = $true
                    break
                }
            }

            if ($keep) {
                $processesToKeep += @{
                    Id = $proc.Id
                    CommandLine = $cmdLine
                }
            } else {
                $processesToKill += @{
                    Id = $proc.Id
                    CommandLine = $cmdLine
                }
            }
        }
    } catch {
        # Skip if can't access
    }
}

if ($processesToKill.Count -eq 0) {
    Write-Host "✅ No residual processes found" -ForegroundColor Green
    exit 0
}

Write-Host "Processes to KEEP:" -ForegroundColor Green
if ($processesToKeep.Count -gt 0) {
    foreach ($p in $processesToKeep) {
        Write-Host "  ✓ PID $($p.Id)" -ForegroundColor Green
        Write-Host "    $($p.CommandLine)" -ForegroundColor Gray
        Write-Host ""
    }
} else {
    Write-Host "  (none)" -ForegroundColor Gray
    Write-Host ""
}

Write-Host "Processes to KILL:" -ForegroundColor Red
foreach ($p in $processesToKill) {
    Write-Host "  ✗ PID $($p.Id)" -ForegroundColor Red
    Write-Host "    $($p.CommandLine)" -ForegroundColor Gray
    Write-Host ""
}

Write-Host "========================================" -ForegroundColor Yellow
$confirm = Read-Host "Kill $($processesToKill.Count) residual process(es)? Type 'YES' to confirm"

if ($confirm -ne 'YES') {
    Write-Host "Cancelled" -ForegroundColor Gray
    exit 0
}

Write-Host ""
Write-Host "Killing residual processes..." -ForegroundColor Yellow

$killedCount = 0
foreach ($p in $processesToKill) {
    try {
        Stop-Process -Id $p.Id -Force
        Write-Host "  ✓ Killed PID $($p.Id)" -ForegroundColor Green
        $killedCount++
    } catch {
        Write-Host "  ✗ Failed to kill PID $($p.Id): $_" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "✅ Killed $killedCount process(es)" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
