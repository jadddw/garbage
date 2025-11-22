Write-Host "Checking remaining tasks..." -ForegroundColor Cyan
Write-Host ""
Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'} | Select-Object TaskName, State | Format-Table -AutoSize
