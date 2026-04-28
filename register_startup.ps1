# ============================================================
# Register SSH Tunnel as Windows Scheduled Task
# Run this script as Administrator (one time only)
# ============================================================

$ScriptPath = "C:\ssh-tunnel\ssh_tunnel.ps1"
$TaskName   = "SSHTunnelAutoConnect"
$LogonUser  = "SYSTEM"

# Check administrator privileges
if (-not ([Security.Principal.WindowsPrincipal] `
          [Security.Principal.WindowsIdentity]::GetCurrent()
         ).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)) {
    Write-Error "Please run this script as Administrator!"
    exit 1
}

# Remove existing task if exists
if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    Write-Host "Old task removed: $TaskName"
}

# Task action
$Action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ScriptPath`""

# Trigger: at system startup
$Trigger = New-ScheduledTaskTrigger -AtStartup

# Task settings
$Settings = New-ScheduledTaskSettingsSet `
    -ExecutionTimeLimit (New-TimeSpan -Days 3650) `
    -RestartCount 99 `
    -RestartInterval (New-TimeSpan -Minutes 1) `
    -StartWhenAvailable `
    -MultipleInstances IgnoreNew

# Register task
Register-ScheduledTask `
    -TaskName    $TaskName `
    -Description "Auto SSH tunnel: aws_lin_singapore / aws_gateway" `
    -Action      $Action `
    -Trigger     $Trigger `
    -Settings    $Settings `
    -RunLevel    Highest `
    -User        $LogonUser | Out-Null

Write-Host ""
Write-Host "Task registered successfully!" -ForegroundColor Green
Write-Host "  Task Name  : $TaskName"
Write-Host "  Script     : $ScriptPath"
Write-Host "  Run As     : $LogonUser"
Write-Host ""

# Start task immediately
Start-ScheduledTask -TaskName $TaskName
Write-Host "Task started." -ForegroundColor Green
Write-Host ""
Write-Host "Check status : Get-ScheduledTask -TaskName '$TaskName'"
Write-Host "Stop task    : Stop-ScheduledTask  -TaskName '$TaskName'"
Write-Host "Remove task  : Unregister-ScheduledTask -TaskName '$TaskName'"
