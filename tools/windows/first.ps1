# The first start of the Windows that tools/on.sh makes: it lets the computer around it in over SSH, with the key beside this file. tools/windows/tools.ps1 does the rest from there.
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$keys = "$env:ProgramData\ssh\administrators_authorized_keys"
New-Item -ItemType Directory -Force (Split-Path -Parent $keys) | Out-Null
Copy-Item "$PSScriptRoot\key.pub" $keys
icacls $keys /inheritance:r /grant "Administrators:F" "SYSTEM:F" | Out-Null
New-Item -Force HKLM:\SOFTWARE\OpenSSH | Out-Null
New-ItemProperty -Force HKLM:\SOFTWARE\OpenSSH -Name DefaultShell -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" | Out-Null
Set-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem LongPathsEnabled 1
Set-ItemProperty HKLM:\SOFTWARE\Microsoft\ServerManager DoNotOpenServerManagerAtLogon 1
powercfg /change monitor-timeout-ac 0
powercfg /change standby-timeout-ac 0
Set-Service sshd -StartupType Automatic
Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private
Enable-NetFirewallRule -Name "OpenSSH-Server-In-TCP"
Start-Service sshd
