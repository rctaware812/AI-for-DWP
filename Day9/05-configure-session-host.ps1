# ============================================================================
# Script: 05-configure-session-host.ps1
# Purpose: Configure and register session host with host pool
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Configures session host and registers with AVD host pool.

.DESCRIPTION
Performs the following on the session host VM:
1. Generates registration token from host pool
2. Downloads RD Session Host Agent
3. Installs and registers agent with host pool
4. Verifies agent installation

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER VMName
The name of the session host VM

.PARAMETER HostPoolName
The name of the host pool to register with

.EXAMPLE
.\05-configure-session-host.ps1 -ResourceGroup "dwp-lab-rg" -VMName "AVD-HOST-01" `
    -HostPoolName "POOL-FIN-01"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$VMName = "AVD-HOST-01",
    
    [Parameter(Mandatory = $true)]
    [string]$HostPoolName = "POOL-FIN-01"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "Configuring Session Host" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

try {
    Write-Host "Parameters:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  VM Name: $VMName"
    Write-Host "  Host Pool: $HostPoolName"
    Write-Host ""
    
    # Step 1: Generate registration token
    Write-Host "Step 1: Generating registration token..." -ForegroundColor Cyan
    
    $expireTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("o")
    
    $hostPoolInfo = az desktopvirtualization hostpool update `
        --resource-group $ResourceGroup `
        --name $HostPoolName `
        --registration-info registration-token-operation=Update expiration-time=$expireTime `
        --output json | ConvertFrom-Json
    
    $registrationToken = $hostPoolInfo.registrationInfo.token
    
    Write-Host "✓ Registration token generated (expires: $($hostPoolInfo.registrationInfo.expirationTime))" -ForegroundColor Green
    Write-Host ""
    
    # Step 2: Install RD Agent on VM
    Write-Host "Step 2: Installing RD Agent on session host..." -ForegroundColor Cyan
    
    $scriptBlock = @"
# Download and install RD Session Host Agent
`$ProgressPreference = 'SilentlyContinue'
`$url = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k'
`$bootUrl = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE'
`$agent = Join-Path `$env:TEMP 'RDAgent.msi'
`$boot = Join-Path `$env:TEMP 'RDAgentBootLoader.msi'

Write-Output 'Downloading RD Boot Loader...'
(New-Object Net.WebClient).DownloadFile(`$bootUrl, `$boot)

Write-Output 'Downloading RD Session Host Agent...'
(New-Object Net.WebClient).DownloadFile(`$url, `$agent)

Write-Output 'Installing RD Boot Loader...'
cmd /c msiexec /i `$boot /quiet /qn /norestart

Write-Output 'Waiting for boot loader initialization...'
Start-Sleep 5

Write-Output 'Installing RD Session Host Agent with registration...'
cmd /c msiexec /i `$agent /quiet /qn /norestart REGISTRATIONTOKEN='$registrationToken'

Write-Output 'Agent installation completed'
Start-Sleep 10

Write-Output 'Checking agent status...'
Get-Service -Name 'Remote Desktop Agent*' -ErrorAction SilentlyContinue | ForEach-Object { `
    Write-Output "Service: `$(`$_.Name) - Status: `$(`$_.Status)"
}
"@
    
    $result = az vm run-command invoke `
        --resource-group $ResourceGroup `
        --name $VMName `
        --command-id RunPowerShellScript `
        --scripts $scriptBlock `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ RD Agent installation initiated on VM" -ForegroundColor Green
    Write-Host ""
    
    # Check if installation was successful
    if ($result.value -and $result.value[0].code -eq "ComponentStatus/StdOut/succeeded") {
        Write-Host "Agent installation output:"
        Write-Host $result.value[0].message -ForegroundColor Cyan
    }
    
    Write-Host ""
    Write-Host "✓ Session host configuration completed successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:"
    Write-Host "  1. Wait 2-3 minutes for agent to register with host pool"
    Write-Host "  2. Run: 06-assign-user-roles.ps1"
    Write-Host "  3. Verify with: 07-verify-deployment.ps1"
}
catch {
    Write-Host "✗ Error configuring session host: $_" -ForegroundColor Red
    exit 1
}
