# ============================================================================
# Script: 04-deploy-session-host.ps1
# Purpose: Deploy AVD Session Host VM with Trusted Launch
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Deploys a Windows 11 multi-session VM for AVD.

.DESCRIPTION
Creates a session host VM (AVD-HOST-01) with:
- Windows 11 Enterprise Multi-session (23H2 AVD optimized)
- Trusted Launch security (Secure Boot + vTPM)
- Standard_B2ms VM size (2 vCPU, 4GB RAM)
- 128GB OS disk

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER VMName
The name of the virtual machine

.PARAMETER Location
The Azure region

.PARAMETER AdminUsername
The local administrator username

.EXAMPLE
.\04-deploy-session-host.ps1 -ResourceGroup "dwp-lab-rg" -VMName "AVD-HOST-01" `
    -Location "centralus" -AdminUsername "avdadmin"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$VMName = "AVD-HOST-01",
    
    [Parameter(Mandatory = $true)]
    [string]$Location = "centralus",
    
    [Parameter(Mandatory = $true)]
    [string]$AdminUsername = "avdadmin"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "Deploying Session Host VM" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

Write-Host "⚠  You will be prompted to enter a password for the administrator account" -ForegroundColor Yellow
Write-Host "   Password requirements:"
Write-Host "   - At least 8 characters"
Write-Host "   - At least 1 uppercase letter"
Write-Host "   - At least 1 lowercase letter"
Write-Host "   - At least 1 number"
Write-Host "   - At least 1 special character" -ForegroundColor Yellow
Write-Host ""

try {
    Write-Host "Parameters:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  VM Name: $VMName"
    Write-Host "  OS: Windows 11 Enterprise Multi-session (23H2 AVD optimized)"
    Write-Host "  Size: Standard_B2ms (2 vCPU, 4GB RAM)"
    Write-Host "  Location: $Location"
    Write-Host "  Admin Username: $AdminUsername"
    Write-Host "  Security: Trusted Launch with Secure Boot and vTPM"
    Write-Host ""
    
    Write-Host "Deploying VM (this may take 10-15 minutes)..." -ForegroundColor Cyan
    
    $vm = az vm create `
        --resource-group $ResourceGroup `
        --name $VMName `
        --image MicrosoftWindowsDesktop:windows-11:win11-23h2-avd:latest `
        --size Standard_B2ms `
        --location $Location `
        --admin-username $AdminUsername `
        --generate-ssh-keys `
        --security-type TrustedLaunch `
        --enable-secure-boot `
        --enable-vtpm `
        --nsg-rule NONE `
        --public-ip-sku Standard `
        --os-disk-size-gb 128 `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ VM deployed successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "VM Details:"
    Write-Host "  Name: $($vm.name)"
    Write-Host "  VM ID: $($vm.id)"
    Write-Host "  Public IP: $($vm.publicIpAddress)"
    Write-Host "  Private IP: $($vm.privateIpAddress)"
    Write-Host "  Provisioning State: $($vm.provisioningState)"
    Write-Host ""
    
    Write-Host "Session host VM deployment completed successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:"
    Write-Host "  1. Wait 5 minutes for Windows initialization"
    Write-Host "  2. Run: 05-configure-session-host.ps1"
}
catch {
    Write-Host "✗ Error deploying VM: $_" -ForegroundColor Red
    exit 1
}
