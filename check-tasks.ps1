# Check Git Auto Sync Tasks
Write-Host "=======================" -ForegroundColor Cyan
Write-Host "Checking Tasks" -ForegroundColor Cyan
Write-Host "=======================" -ForegroundColor Cyan

Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'} | Select-Object TaskName, State | Format-Table -AutoSize

Write-Host ""
Write-Host "Checking specific tasks:" -ForegroundColor Cyan
Write-Host "[Task 2] Git-Auto-Sync-CloudMusic: " -NoNewline
if (Get-ScheduledTask -TaskName 'Git-Auto-Sync-CloudMusic' -ErrorAction SilentlyContinue) {
    Write-Host "EXISTS" -ForegroundColor Red
} else {
    Write-Host "DELETED OK" -ForegroundColor Green
}

Write-Host "[Task 4] Git-Auto-Sync-Kivy-Env: " -NoNewline
if (Get-ScheduledTask -TaskName 'Git-Auto-Sync-Kivy-Env' -ErrorAction SilentlyContinue) {
    Write-Host "EXISTS" -ForegroundColor Red
} else {
    Write-Host "DELETED OK" -ForegroundColor Green
}
