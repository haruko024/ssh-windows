# --- Self-elevate script if not running as Administrator ---
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltinRole] "Administrator"))
{
    Start-Process powershell "-ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# Install OpenSSH Server capability if not already installed
$sshCapability = Get-WindowsCapability -Online | Where-Object { $_.Name -like 'OpenSSH.Server*' }
if ($sshCapability.State -ne 'Installed') {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
}

# Start and configure SSH service
if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) {
    Write-Host "SSHD service not found. It should be installed after OpenSSH capability is added."
} else {
    if ((Get-Service sshd).Status -ne 'Running') {
        Start-Service sshd
    }
    Set-Service -Name sshd -StartupType 'Automatic'
}

# Create firewall rule if it doesn't already exist
if (-not (Get-NetFirewallRule -Name 'sshd' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name sshd `
        -DisplayName 'OpenSSH SSH Server' `
        -Enabled True `
        -Direction Inbound `
        -Protocol TCP `
        -Action Allow `
        -LocalPort 22
}
