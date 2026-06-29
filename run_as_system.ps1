# run_as_system.ps1 - ダブルクリックで実行可能（自動で管理者昇格）
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell -Verb RunAs -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

$taskName   = "AutoUnlockPIN"
$scriptPath = "C:\vscode\keeponline\unlock_pin.ps1"

Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue

$action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NonInteractive -ExecutionPolicy Bypass -File `"$scriptPath`""

$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddHours(1)

$principal = New-ScheduledTaskPrincipal `
    -UserId "SYSTEM" `
    -LogonType ServiceAccount `
    -RunLevel Highest

Register-ScheduledTask `
    -TaskName $taskName `
    -Action $action `
    -Trigger $trigger `
    -Principal $principal `
    -Force | Out-Null

Write-Host "タスク登録完了。今すぐ実行します..." -ForegroundColor Cyan
Write-Host "（30秒後にロック画面へ送信されます）" -ForegroundColor Yellow

Start-ScheduledTask -TaskName $taskName
Write-Host "タスク開始済み。今すぐ画面をロックしてください。" -ForegroundColor Green
pause