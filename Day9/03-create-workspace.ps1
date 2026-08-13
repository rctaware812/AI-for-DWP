# ============================================================================
# Script: 03-create-workspace.ps1
# Purpose: Create AVD Workspace and register application group
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Creates an Azure Virtual Desktop workspace.

.DESCRIPTION
Deploys a workspace (FinBridge-Workspace) that publishes the application
group to the user feed in the Remote Desktop client.

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER WorkspaceName
The name of the workspace to create

.PARAMETER AppGroupName
The name of the application group to register

.PARAMETER Location
The Azure region

.PARAMETER SubscriptionId
The Azure subscription ID

.EXAMPLE
.\03-create-workspace.ps1 -ResourceGroup "dwp-lab-rg" -WorkspaceName "FinBridge-Workspace" `
    -AppGroupName "FinBridge-DAG" -Location "centralus" -SubscriptionId "a6ef000d-c479-4e39-bc3c-090bfa19f447"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$WorkspaceName = "FinBridge-Workspace",
    
    [Parameter(Mandatory = $true)]
    [string]$AppGroupName = "FinBridge-DAG",
    
    [Parameter(Mandatory = $true)]
    [string]$Location = "centralus",
    
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId = "a6ef000d-c479-4e39-bc3c-090bfa19f447"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "Creating AVD Workspace" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

try {
    Write-Host "Parameters:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  Workspace Name: $WorkspaceName"
    Write-Host "  Application Group: $AppGroupName"
    Write-Host "  Location: $Location"
    Write-Host ""
    
    # Build application group ARM path
    $appGroupArmPath = "/subscriptions/$SubscriptionId/resourcegroups/$ResourceGroup/providers/Microsoft.DesktopVirtualization/applicationgroups/$AppGroupName"
    
    Write-Host "Creating workspace..." -ForegroundColor Cyan
    
    $workspace = az desktopvirtualization workspace create `
        --resource-group $ResourceGroup `
        --name $WorkspaceName `
        --location $Location `
        --application-group-references $appGroupArmPath `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ Workspace created successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "Workspace Details:"
    Write-Host "  Name: $($workspace.name)"
    Write-Host "  Location: $($workspace.location)"
    Write-Host "  App Group References: $($workspace.applicationGroupReferences.Count) group(s)"
    Write-Host "  ID: $($workspace.id)"
    Write-Host ""
    
    Write-Host "Workspace creation completed successfully!" -ForegroundColor Green
}
catch {
    Write-Host "✗ Error creating workspace: $_" -ForegroundColor Red
    exit 1
}
