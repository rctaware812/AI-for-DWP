# ============================================================================
# Script: 08-fix-agent-registration.ps1
# Purpose: Fix RD Agent registration failure
# Author: AVD Support
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Fixes RD Agent registration by reinstalling with fresh token.

.DESCRIPTION
1. Uninstalls old RD Agent
2. Generates fresh registration token
3. Reinstalls RD Agent with new token
4. Verifies registration
5. Monitors session host appearance in pool

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER VMName
The session host VM name

.PARAMETER HostPoolName
The host pool name

.EXAMPLE
.\08-fix-agent-registration.ps1 -ResourceGroup "dwp-lab-rg" -VMName "AVD-HOST-01" -HostPoolName "POOL-FIN-01"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$VMName = "AVD-HOST-01",
    
    [Parameter(Mandatory = $true)]
    [string]$HostPoolName = "POOL-FIN-01"
)

$ErrorActionPreference = "Continue"

Write-Host "╔══════════════════════════════════════════════════╗" -ForegroundColor Red
Write-Host "║     FIXING RD AGENT REGISTRATION                ║" -ForegroundColor Red
Write-Host "╚══════════════════════════════════════════════════╝" -ForegroundColor Red
Write-Host ""

# Step 1: Generate fresh registration token
Write-Host "Step 1: Generating fresh registration token..." -ForegroundColor Yellow
try {
    $expireTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("o")
    
    $hostPoolInfo = az desktopvirtualization hostpool update `
        --resource-group $ResourceGroup `
        --name $HostPoolName `
        --registration-info registration-token-operation=Update expiration-time=$expireTime `
        --output json | ConvertFrom-Json
    
    $registrationToken = $hostPoolInfo.registrationInfo.token
    Write-Host "✓ Token generated (expires: $($hostPoolInfo.registrationInfo.expirationTime))" -ForegroundColor Green
}
catch {
    Write-Host "✗ Failed to generate token: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 2: Uninstall old agent
Write-Host "Step 2: Uninstalling old RD Agent..." -ForegroundColor Yellow
try {
    $uninstallScript = @'
# Stop services
Stop-Service RdAgent -ErrorAction SilentlyContinue -Force
Stop-Service RDAgentBootLoader -ErrorAction SilentlyContinue -Force
Start-Sleep 2

# Uninstall via registry
$uninstallString = Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' | 
    Where-Object {$_.DisplayName -match 'Remote Desktop|RDAgent'} | 
    Select-Object -First 1

if ($uninstallString) {
    Write-Output "Found installation: $($uninstallString.DisplayName)"
    & cmd /c $uninstallString.UninstallString /quiet /qn /norestart
    Start-Sleep 5
}

Write-Output "Old agent uninstallation completed"
'@
    
    az vm run-command invoke `
        --resource-group $ResourceGroup `
        --name $VMName `
        --command-id RunPowerShellScript `
        --scripts $uninstallScript `
        --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | ForEach-Object {
            if ($_.message) { Write-Host "   VM: $($_.message)" -ForegroundColor Gray }
        }
    
    Write-Host "✓ Old agent uninstalled" -ForegroundColor Green
}
catch {
    Write-Host "⚠ Uninstall warning: $_" -ForegroundColor Yellow
}

Write-Host ""

# Step 3: Download and install fresh agent
Write-Host "Step 3: Installing fresh RD Agent with new token..." -ForegroundColor Yellow
try {
    $installScript = @"
`$ProgressPreference = 'SilentlyContinue'
`$ErrorActionPreference = 'Continue'

`$bootUrl = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE'
`$agentUrl = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k'
`$bootPath = Join-Path `$env:TEMP 'RDAgentBootLoader.msi'
`$agentPath = Join-Path `$env:TEMP 'RDAgent.msi'

try {
    Write-Output 'Downloading RD Boot Loader...'
    `$webClient = New-Object Net.WebClient
    `$webClient.DownloadFile(`$bootUrl, `$bootPath)
    Write-Output 'Boot Loader downloaded'
} catch {
    Write-Output "Download failed: `$_"
}

try {
    Write-Output 'Downloading RD Agent...'
    `$webClient.DownloadFile(`$agentUrl, `$agentPath)
    Write-Output 'Agent downloaded'
} catch {
    Write-Output "Download failed: `$_"
}

Write-Output 'Installing Boot Loader...'
cmd /c msiexec /i `$bootPath /quiet /qn /norestart

Write-Output 'Waiting for initialization...'
Start-Sleep 5

Write-Output 'Installing Agent with registration token...'
cmd /c msiexec /i `$agentPath /quiet /qn /norestart REGISTRATIONTOKEN='$registrationToken'

Write-Output 'Installation complete - waiting for service start...'
Start-Sleep 10

Write-Output 'Checking service status...'
Get-Service RdAgent -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType
"@

    az vm run-command invoke `
        --resource-group $ResourceGroup `
        --name $VMName `
        --command-id RunPowerShellScript `
        --scripts $installScript `
        --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | ForEach-Object {
            if ($_.message) { Write-Host $_.message -ForegroundColor Cyan }
        }
    
    Write-Host "✓ Agent installation completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Installation failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 4: Verify agent service is running
Write-Host "Step 4: Verifying agent service..." -ForegroundColor Yellow
Start-Sleep 5
try {
    $checkScript = 'Get-Service RdAgent -ErrorAction SilentlyContinue | Select-Object Name, Status | ConvertTo-Json'
    
    $serviceStatus = az vm run-command invoke `
        --resource-group $ResourceGroup `
        --name $VMName `
        --command-id RunPowerShellScript `
        --scripts $checkScript `
        --output json | ConvertFrom-Json
    
    $message = $serviceStatus.value[0].message
    Write-Host "   Service Status: $message" -ForegroundColor Cyan
    
    if ($message -match '"Status":\s*4' -or $message -match 'Stopped') {
        Write-Host "   ⚠ Service is still stopped - attempting restart..." -ForegroundColor Yellow
        
        # Try to manually restart the service
        $restartScript = @'
Start-Service RdAgent -ErrorAction SilentlyContinue
Start-Sleep 3
Get-Service RdAgent -ErrorAction SilentlyContinue | Select-Object Name, Status
'@
        
        az vm run-command invoke `
            --resource-group $ResourceGroup `
            --name $VMName `
            --command-id RunPowerShellScript `
            --scripts $restartScript `
            --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | ForEach-Object {
                if ($_.message) { Write-Host "   Restart Result: $($_.message)" -ForegroundColor Green }
            }
    }
}
catch {
    Write-Host "⚠ Service check issue: $_" -ForegroundColor Yellow
}

Write-Host ""

# Step 5: Monitor registration
Write-Host "Step 5: Monitoring session host registration..." -ForegroundColor Yellow
Write-Host "   (This typically takes 2-5 minutes...)" -ForegroundColor Gray
Write-Host ""

$maxAttempts = 20
$attempt = 0
$found = $false

while ($attempt -lt $maxAttempts -and -not $found) {
    $attempt++
    Write-Host "   Checking... (Attempt $attempt/$maxAttempts)" -ForegroundColor Gray
    
    try {
        $token = az account get-access-token --query accessToken -o tsv
        $uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/$ResourceGroup/providers/Microsoft.DesktopVirtualization/hostpools/$HostPoolName/sessionHosts?api-version=2021-07-12"
        
        $headers = @{
            "Authorization" = "Bearer $token"
            "Content-Type" = "application/json"
        }
        
        $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get -ErrorAction Stop
        
        if ($response.value -and $response.value.Count -gt 0) {
            Write-Host "   ✓ Session host found in pool!" -ForegroundColor Green
            foreach ($host in $response.value) {
                $hostName = $host.name.Split('/')[-1]
                Write-Host "     Host: $hostName" -ForegroundColor Green
                Write-Host "     Status: $($host.properties.status)" -ForegroundColor Green
                Write-Host "     Last Heartbeat: $($host.properties.lastHeartBeat)" -ForegroundColor Green
            }
            $found = $true
        }
    }
    catch {
        # Silently continue checking
    }
    
    if (-not $found -and $attempt -lt $maxAttempts) {
        Start-Sleep 5
    }
}

if (-not $found) {
    Write-Host "   ⚠ Session host not yet visible in pool" -ForegroundColor Yellow
    Write-Host "   (This can take up to 10 minutes. Check again in 5 minutes)" -ForegroundColor Gray
}

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║     FIX SCRIPT COMPLETED                         ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════════════════╝" -ForegroundColor Green

Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Cyan
Write-Host "1. Wait 5-10 minutes for session host to appear in pool"
Write-Host "2. Try connecting via AVD Client: https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct"
Write-Host "3. If still not showing, check VM Event Logs for RDAgent errors"
Write-Host ""
