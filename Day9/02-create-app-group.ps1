# ============================================================================
# Script: 02-create-app-group.ps1
# Purpose: Create AVD Application Group (Desktop type)
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Creates an Azure Virtual Desktop application group linked to host pool.

.DESCRIPTION
Deploys a desktop application group (FinBridge-DAG) that publishes the
full desktop from the host pool to users.

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER AppGroupName
The name of the application group to create

.PARAMETER HostPoolName
The name of the host pool to link to

.PARAMETER Location
The Azure region

.PARAMETER SubscriptionId
The Azure subscription ID

.EXAMPLE
.\02-create-app-group.ps1 -ResourceGroup "dwp-lab-rg" -AppGroupName "FinBridge-DAG" `
    -HostPoolName "POOL-FIN-01" -Location "centralus" -SubscriptionId "a6ef000d-c479-4e39-bc3c-090bfa19f447"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$AppGroupName = "FinBridge-DAG",
    
    [Parameter(Mandatory = $true)]
    [string]$HostPoolName = "POOL-FIN-01",
    
    [Parameter(Mandatory = $true)]
    [string]$Location = "centralus",
    
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId = "a6ef000d-c479-4e39-bc3c-090bfa19f447"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "Creating AVD Application Group" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

try {
    Write-Host "Parameters:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  App Group Name: $AppGroupName"
    Write-Host "  Host Pool: $HostPoolName"
    Write-Host "  Location: $Location"
    Write-Host ""
    
    # Build host pool ARM path
    $hostPoolArmPath = "/subscriptions/$SubscriptionId/resourcegroups/$ResourceGroup/providers/Microsoft.DesktopVirtualization/hostpools/$HostPoolName"
    
    Write-Host "Creating application group..." -ForegroundColor Cyan
    
    $appGroup = az desktopvirtualization applicationgroup create `
        --resource-group $ResourceGroup `
        --name $AppGroupName `
        --location $Location `
        --host-pool-arm-path $hostPoolArmPath `
        --application-group-type Desktop `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ Application group created successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "Application Group Details:"
    Write-Host "  Name: $($appGroup.name)"
    Write-Host "  Type: $($appGroup.applicationGroupType)"
    Write-Host "  Host Pool: $($appGroup.hostPoolArmPath.Split('/')[-1])"
    Write-Host "  ID: $($appGroup.id)"
    Write-Host ""
    
    Write-Host "Application group creation completed successfully!" -ForegroundColor Green
}
catch {
    Write-Host "✗ Error creating application group: $_" -ForegroundColor Red
    exit 1
}
