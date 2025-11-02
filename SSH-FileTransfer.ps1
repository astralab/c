# PowerShell SSH and File Transfer Script
# Supports both native OpenSSH (Windows 10+) and Posh-SSH module

<#
.SYNOPSIS
    PowerShell script for SSH connections and file transfers
.DESCRIPTION
    Demonstrates multiple methods for SSH connectivity and file transfers:
    - Native OpenSSH (SCP)
    - Posh-SSH module (SFTP/SCP)
.NOTES
    Requirements:
    - Windows 10/11 with OpenSSH Client feature enabled, or
    - Posh-SSH module: Install-Module -Name Posh-SSH -Force
#>

# ============================================
# Configuration
# ============================================
$sshHost = "example.com"           # Remote SSH server
$sshUser = "username"               # SSH username
$sshPort = 22                       # SSH port (default: 22)
$localFilePath = "C:\local\file.txt"
$remoteFilePath = "/home/user/file.txt"

# ============================================
# Method 1: Native OpenSSH (SCP) - Windows 10+
# ============================================

function Transfer-FileWithSCP {
    param(
        [Parameter(Mandatory=$true)]
        [string]$HostName,

        [Parameter(Mandatory=$true)]
        [string]$UserName,

        [Parameter(Mandatory=$true)]
        [string]$LocalPath,

        [Parameter(Mandatory=$true)]
        [string]$RemotePath,

        [int]$Port = 22,

        [ValidateSet('Upload', 'Download')]
        [string]$Direction = 'Upload',

        [string]$PrivateKeyPath = $null
    )

    try {
        # Build SCP command
        $scpArgs = @()

        if ($Port -ne 22) {
            $scpArgs += "-P", $Port
        }

        if ($PrivateKeyPath) {
            $scpArgs += "-i", $PrivateKeyPath
        }

        # Add source and destination
        if ($Direction -eq 'Upload') {
            $scpArgs += $LocalPath, "${UserName}@${HostName}:${RemotePath}"
            Write-Host "Uploading $LocalPath to ${HostName}:${RemotePath}..." -ForegroundColor Cyan
        } else {
            $scpArgs += "${UserName}@${HostName}:${RemotePath}", $LocalPath
            Write-Host "Downloading ${HostName}:${RemotePath} to $LocalPath..." -ForegroundColor Cyan
        }

        # Execute SCP
        & scp $scpArgs

        if ($LASTEXITCODE -eq 0) {
            Write-Host "File transfer completed successfully!" -ForegroundColor Green
            return $true
        } else {
            Write-Host "File transfer failed with exit code: $LASTEXITCODE" -ForegroundColor Red
            return $false
        }
    }
    catch {
        Write-Host "Error during file transfer: $_" -ForegroundColor Red
        return $false
    }
}

# ============================================
# Method 2: Posh-SSH Module (SFTP)
# ============================================

function Transfer-FileWithPoshSSH {
    param(
        [Parameter(Mandatory=$true)]
        [string]$HostName,

        [Parameter(Mandatory=$true)]
        [string]$UserName,

        [Parameter(Mandatory=$true)]
        [string]$Password,

        [Parameter(Mandatory=$true)]
        [string]$LocalPath,

        [Parameter(Mandatory=$true)]
        [string]$RemotePath,

        [int]$Port = 22,

        [ValidateSet('Upload', 'Download')]
        [string]$Direction = 'Upload'
    )

    try {
        # Check if Posh-SSH is installed
        if (-not (Get-Module -ListAvailable -Name Posh-SSH)) {
            Write-Host "Posh-SSH module not found. Installing..." -ForegroundColor Yellow
            Install-Module -Name Posh-SSH -Force -Scope CurrentUser
        }

        Import-Module Posh-SSH

        # Create credential
        $securePassword = ConvertTo-SecureString $Password -AsPlainText -Force
        $credential = New-Object System.Management.Automation.PSCredential($UserName, $securePassword)

        # Establish SFTP session
        Write-Host "Connecting to $HostName..." -ForegroundColor Cyan
        $sftpSession = New-SFTPSession -ComputerName $HostName -Credential $credential -Port $Port -AcceptKey

        if ($Direction -eq 'Upload') {
            Write-Host "Uploading $LocalPath to ${RemotePath}..." -ForegroundColor Cyan
            Set-SFTPItem -SessionId $sftpSession.SessionId -Path $LocalPath -Destination $RemotePath
        } else {
            Write-Host "Downloading $RemotePath to ${LocalPath}..." -ForegroundColor Cyan
            Get-SFTPItem -SessionId $sftpSession.SessionId -Path $RemotePath -Destination $LocalPath
        }

        # Close session
        Remove-SFTPSession -SessionId $sftpSession.SessionId | Out-Null
        Write-Host "File transfer completed successfully!" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "Error during file transfer: $_" -ForegroundColor Red
        return $false
    }
}

# ============================================
# Method 3: SSH Command Execution
# ============================================

function Invoke-SSHCommand {
    param(
        [Parameter(Mandatory=$true)]
        [string]$HostName,

        [Parameter(Mandatory=$true)]
        [string]$UserName,

        [Parameter(Mandatory=$true)]
        [string]$Command,

        [int]$Port = 22,

        [string]$PrivateKeyPath = $null
    )

    try {
        $sshArgs = @()

        if ($Port -ne 22) {
            $sshArgs += "-p", $Port
        }

        if ($PrivateKeyPath) {
            $sshArgs += "-i", $PrivateKeyPath
        }

        $sshArgs += "${UserName}@${HostName}", $Command

        Write-Host "Executing command on ${HostName}..." -ForegroundColor Cyan
        $output = & ssh $sshArgs

        if ($LASTEXITCODE -eq 0) {
            Write-Host "Command executed successfully!" -ForegroundColor Green
            return $output
        } else {
            Write-Host "Command failed with exit code: $LASTEXITCODE" -ForegroundColor Red
            return $null
        }
    }
    catch {
        Write-Host "Error executing SSH command: $_" -ForegroundColor Red
        return $null
    }
}

# ============================================
# Method 4: Posh-SSH Command Execution
# ============================================

function Invoke-SSHCommandWithPoshSSH {
    param(
        [Parameter(Mandatory=$true)]
        [string]$HostName,

        [Parameter(Mandatory=$true)]
        [string]$UserName,

        [Parameter(Mandatory=$true)]
        [string]$Password,

        [Parameter(Mandatory=$true)]
        [string]$Command,

        [int]$Port = 22
    )

    try {
        # Check if Posh-SSH is installed
        if (-not (Get-Module -ListAvailable -Name Posh-SSH)) {
            Write-Host "Posh-SSH module not found. Installing..." -ForegroundColor Yellow
            Install-Module -Name Posh-SSH -Force -Scope CurrentUser
        }

        Import-Module Posh-SSH

        # Create credential
        $securePassword = ConvertTo-SecureString $Password -AsPlainText -Force
        $credential = New-Object System.Management.Automation.PSCredential($UserName, $securePassword)

        # Establish SSH session
        Write-Host "Connecting to $HostName..." -ForegroundColor Cyan
        $sshSession = New-SSHSession -ComputerName $HostName -Credential $credential -Port $Port -AcceptKey

        # Execute command
        Write-Host "Executing command..." -ForegroundColor Cyan
        $result = Invoke-SSHCommand -SessionId $sshSession.SessionId -Command $Command

        # Close session
        Remove-SSHSession -SessionId $sshSession.SessionId | Out-Null

        Write-Host "Command executed successfully!" -ForegroundColor Green
        return $result.Output
    }
    catch {
        Write-Host "Error executing SSH command: $_" -ForegroundColor Red
        return $null
    }
}

# ============================================
# Example Usage
# ============================================

function Show-Examples {
    Write-Host "`n=== PowerShell SSH & File Transfer Examples ===" -ForegroundColor Yellow

    Write-Host "`n1. Upload file using native SCP:" -ForegroundColor Cyan
    Write-Host "   Transfer-FileWithSCP -HostName 'server.com' -UserName 'user' -LocalPath 'C:\file.txt' -RemotePath '/home/user/file.txt' -Direction 'Upload'"

    Write-Host "`n2. Download file using native SCP:" -ForegroundColor Cyan
    Write-Host "   Transfer-FileWithSCP -HostName 'server.com' -UserName 'user' -LocalPath 'C:\file.txt' -RemotePath '/home/user/file.txt' -Direction 'Download'"

    Write-Host "`n3. Upload with SSH key:" -ForegroundColor Cyan
    Write-Host "   Transfer-FileWithSCP -HostName 'server.com' -UserName 'user' -LocalPath 'C:\file.txt' -RemotePath '/home/user/file.txt' -PrivateKeyPath 'C:\Users\user\.ssh\id_rsa'"

    Write-Host "`n4. Upload using Posh-SSH (SFTP):" -ForegroundColor Cyan
    Write-Host "   Transfer-FileWithPoshSSH -HostName 'server.com' -UserName 'user' -Password 'password' -LocalPath 'C:\file.txt' -RemotePath '/home/user/file.txt' -Direction 'Upload'"

    Write-Host "`n5. Execute SSH command (native):" -ForegroundColor Cyan
    Write-Host "   Invoke-SSHCommand -HostName 'server.com' -UserName 'user' -Command 'ls -la /home/user'"

    Write-Host "`n6. Execute SSH command (Posh-SSH):" -ForegroundColor Cyan
    Write-Host "   Invoke-SSHCommandWithPoshSSH -HostName 'server.com' -UserName 'user' -Password 'password' -Command 'ls -la /home/user'"

    Write-Host "`n7. Transfer multiple files:" -ForegroundColor Cyan
    Write-Host @"
   `$files = @('C:\file1.txt', 'C:\file2.txt', 'C:\file3.txt')
   foreach (`$file in `$files) {
       `$fileName = Split-Path `$file -Leaf
       Transfer-FileWithSCP -HostName 'server.com' -UserName 'user' -LocalPath `$file -RemotePath "/home/user/`$fileName" -Direction 'Upload'
   }
"@

    Write-Host "`n" -ForegroundColor Yellow
}

# Display examples
Show-Examples

# ============================================
# Quick Start Template
# ============================================

<#
# Uncomment and modify these examples to use:

# Example 1: Upload a file
Transfer-FileWithSCP `
    -HostName "your-server.com" `
    -UserName "your-username" `
    -LocalPath "C:\path\to\local\file.txt" `
    -RemotePath "/path/to/remote/file.txt" `
    -Direction "Upload"

# Example 2: Download a file
Transfer-FileWithSCP `
    -HostName "your-server.com" `
    -UserName "your-username" `
    -LocalPath "C:\path\to\local\file.txt" `
    -RemotePath "/path/to/remote/file.txt" `
    -Direction "Download"

# Example 3: Execute remote command
$output = Invoke-SSHCommand `
    -HostName "your-server.com" `
    -UserName "your-username" `
    -Command "uptime"
Write-Host $output
#>
