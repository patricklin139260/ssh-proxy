# ============================================================
# SSH Tunnel Auto-Connect Script
# Connect to aws_lin_singapore and aws_gateway (Lightsail)
# ============================================================

# ---------- Config ----------
$SSH_KEY       = "C:\Users\Administrator\.ssh\id_ed25519"
$KNOWN_HOSTS   = "C:\Users\Administrator\.ssh\known_hosts"
$SSH_USER      = "ubuntu"
$LOG_DIR       = "C:\ssh-tunnel-logs"

$SG_HOST       = "aws_lin_singapore"
$SG_LOCAL_PORT = 17900

$GW_HOST       = "aws_gateway"
$GW_LOCAL_PORT = 17891
# ----------------------------

if (-not (Test-Path $LOG_DIR)) {
    New-Item -ItemType Directory -Path $LOG_DIR | Out-Null
}

$LogFile = "$LOG_DIR\tunnel_$(Get-Date -Format 'yyyyMMdd').log"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$timestamp] $Message"
    Write-Host $line
    Add-Content -Path $LogFile -Value $line
}

function Start-SSHTunnel {
    param(
        [string]$Label,
        [string]$HostName,
        [string]$User,
        [int]$LocalPort
    )

    $sshArgs = "-N -T " +
               "-D 127.0.0.1:$LocalPort " +
               "-o ServerAliveInterval=30 " +
               "-o ServerAliveCountMax=3 " +
               "-o ExitOnForwardFailure=yes " +
               "-o StrictHostKeyChecking=yes " +
               "-o UserKnownHostsFile=`"$KNOWN_HOSTS`" " +
               "-i `"$SSH_KEY`" " +
               "$User@$HostName"

    Write-Log "[$Label] Starting tunnel -> $User@$HostName  SOCKS5 port:$LocalPort"

    $proc = Start-Process -FilePath "ssh" `
                          -ArgumentList $sshArgs `
                          -NoNewWindow `
                          -PassThru `
                          -RedirectStandardError "$LOG_DIR\${Label}_err.log"
    return $proc
}

function Watch-Tunnels {
    $procSG = $null
    $procGW = $null

    while ($true) {

        if ($null -eq $procSG -or $procSG.HasExited) {
            if ($null -ne $procSG) {
                Write-Log "[aws_lin_singapore] Tunnel disconnected (exit code $($procSG.ExitCode)), reconnecting in 5s..."
                Start-Sleep -Seconds 5
            }
            $procSG = Start-SSHTunnel -Label "aws_lin_singapore" `
                                      -HostName  $SG_HOST `
                                      -User      $SSH_USER `
                                      -LocalPort $SG_LOCAL_PORT
        }

        if ($null -eq $procGW -or $procGW.HasExited) {
            if ($null -ne $procGW) {
                Write-Log "[aws_gateway] Tunnel disconnected (exit code $($procGW.ExitCode)), reconnecting in 5s..."
                Start-Sleep -Seconds 5
            }
            $procGW = Start-SSHTunnel -Label "aws_gateway" `
                                      -HostName  $GW_HOST `
                                      -User      $SSH_USER `
                                      -LocalPort $GW_LOCAL_PORT
        }

        Start-Sleep -Seconds 10
    }
}

# ============================================================
Write-Log "========== SSH Tunnel Service Starting =========="
Write-Log "Key file   : $SSH_KEY"
Write-Log "Known Hosts: $KNOWN_HOSTS"
Write-Log "SOCKS5 ports -> singapore:$SG_LOCAL_PORT  gateway:$GW_LOCAL_PORT"

Watch-Tunnels
