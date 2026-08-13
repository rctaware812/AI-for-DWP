# ============================================================================
# Script: 00-run-all-steps.ps1
# Purpose: Master script to execute full AVD provisioning workflow
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Master orchestration script for complete AVD deployment.

.DESCRIPTION
Executes all provisioning steps in sequence:
1. Create host pool
2. Create application group
3. Create workspace
4. Deploy session host VM
5. Configure and register session host
6. Assign user roles
7. Verify deployment

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER HostPoolName
The name of the host pool to create

.PARAMETER AppGroupName
The name of the application group to create

.PARAMETER WorkspaceName
The name of the workspace to create

.PARAMETER VMName
The name of the session host VM to create

.PARAMETER Location
The Azure region

.PARAMETER AdminUsername
The local admin username for the VM

.PARAMETER UserEmail
The user email to grant access roles

.PARAMETER SubscriptionId
The Azure subscription ID

.EXAMPLE
.\00-run-all-steps.ps1 -ResourceGroup "dwp-lab-rg" -HostPoolName "POOL-FIN-01" `
    -AppGroupName "FinBridge-DAG" -WorkspaceName "FinBridge-Workspace" `
    -VMName "AVD-HOST-01" -Location "centralus" -AdminUsername "avdadmin" `
    -UserEmail "p18@zippyops.in" -SubscriptionId "a6ef000d-c479-4e39-bc3c-090bfa19f447"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$HostPoolName = "POOL-FIN-01",
    
    [Parameter(Mandatory = $true)]
    [string]$AppGroupName = "FinBridge-DAG",
    
    [Parameter(Mandatory = $true)]
    [string]$WorkspaceName = "FinBridge-Workspace",
    
    [Parameter(Mandatory = $true)]
    [string]$VMName = "AVD-HOST-01",
    
    [Parameter(Mandatory = $true)]
    [string]$Location = "centralus",
    
    [Parameter(Mandatory = $true)]
    [string]$AdminUsername = "avdadmin",
    
    [Parameter(Mandatory = $true)]
    [string]$UserEmail = "p18@zippyops.in",
    
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId = "a6ef000d-c479-4e39-bc3c-090bfa19f447"
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║   Azure Virtual Desktop Provisioning - Master Script          ║" -ForegroundColor Green
Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""

Write-Host "Configuration:" -ForegroundColor Cyan
Write-Host "  Resource Group: $ResourceGroup"
Write-Host "  Region: $Location"
Write-Host "  Host Pool: $HostPoolName"
Write-Host "  Session Host: $VMName"
Write-Host "  User: $UserEmail"
Write-Host ""

Write-Host "This script will execute the following steps:" -ForegroundColor Yellow
Write-Host "  1. Create Host Pool (POOL-FIN-01)"
Write-Host "  2. Create Application Group (FinBridge-DAG)"
Write-Host "  3. Create Workspace (FinBridge-Workspace)"
Write-Host "  4. Deploy Session Host VM (AVD-HOST-01)"
Write-Host "  5. Configure and Register Session Host"
Write-Host "  6. Assign User Roles"
Write-Host "  7. Verify Deployment"
Write-Host ""

$continue = Read-Host "Continue with deployment? (yes/no)"
if ($continue -ne "yes") {
    Write-Host "Deployment cancelled." -ForegroundColor Yellow
    exit 0
}

Write-Host ""
$startTime = Get-Date

# Step 1: Create Host Pool
Write-Host "STEP 1/7: Creating Host Pool..." -ForegroundColor Cyan
try {
    & "$scriptDir\01-create-host-pool.ps1" `
        -ResourceGroup $ResourceGroup `
        -HostPoolName $HostPoolName `
        -Location $Location
    Write-Host "✓ Step 1 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 1 failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 2: Create Application Group
Write-Host "STEP 2/7: Creating Application Group..." -ForegroundColor Cyan
try {
    & "$scriptDir\02-create-app-group.ps1" `
        -ResourceGroup $ResourceGroup `
        -AppGroupName $AppGroupName `
        -HostPoolName $HostPoolName `
        -Location $Location `
        -SubscriptionId $SubscriptionId
    Write-Host "✓ Step 2 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 2 failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 3: Create Workspace
Write-Host "STEP 3/7: Creating Workspace..." -ForegroundColor Cyan
try {
    & "$scriptDir\03-create-workspace.ps1" `
        -ResourceGroup $ResourceGroup `
        -WorkspaceName $WorkspaceName `
        -AppGroupName $AppGroupName `
        -Location $Location `
        -SubscriptionId $SubscriptionId
    Write-Host "✓ Step 3 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 3 failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 4: Deploy Session Host VM
Write-Host "STEP 4/7: Deploying Session Host VM..." -ForegroundColor Cyan
Write-Host "⚠  This will take 10-15 minutes. Please wait..." -ForegroundColor Yellow
try {
    & "$scriptDir\04-deploy-session-host.ps1" `
        -ResourceGroup $ResourceGroup `
        -VMName $VMName `
        -Location $Location `
        -AdminUsername $AdminUsername
    Write-Host "✓ Step 4 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 4 failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 5: Configure Session Host
Write-Host "STEP 5/7: Configuring Session Host..." -ForegroundColor Cyan
try {
    & "$scriptDir\05-configure-session-host.ps1" `
        -ResourceGroup $ResourceGroup `
        -VMName $VMName `
        -HostPoolName $HostPoolName
    Write-Host "✓ Step 5 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 5 failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 6: Assign User Roles
Write-Host "STEP 6/7: Assigning User Roles..." -ForegroundColor Cyan
try {
    & "$scriptDir\06-assign-user-roles.ps1" `
        -ResourceGroup $ResourceGroup `
        -UserEmail $UserEmail `
        -AppGroupName $AppGroupName `
        -VMName $VMName `
        -SubscriptionId $SubscriptionId
    Write-Host "✓ Step 6 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 6 failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 7: Verify Deployment
Write-Host "STEP 7/7: Verifying Deployment..." -ForegroundColor Cyan
try {
    & "$scriptDir\07-verify-deployment.ps1" `
        -ResourceGroup $ResourceGroup `
        -HostPoolName $HostPoolName `
        -AppGroupName $AppGroupName `
        -WorkspaceName $WorkspaceName `
        -VMName $VMName `
        -UserEmail $UserEmail `
        -SubscriptionId $SubscriptionId
    Write-Host "✓ Step 7 completed" -ForegroundColor Green
}
catch {
    Write-Host "✗ Step 7 failed: $_" -ForegroundColor Red
    exit 1
}

$endTime = Get-Date
$duration = $endTime - $startTime

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║             ✓ DEPLOYMENT COMPLETED SUCCESSFULLY               ║" -ForegroundColor Green
Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""

Write-Host "Summary:" -ForegroundColor Green
Write-Host "  Total Duration: $($duration.Minutes)m $($duration.Seconds)s"
Write-Host "  Host Pool: $HostPoolName ✓"
Write-Host "  Workspace: $WorkspaceName ✓"
Write-Host "  Session Host: $VMName ✓"
Write-Host "  User Access: $UserEmail ✓"
Write-Host ""

Write-Host "Your AVD environment is ready for use!" -ForegroundColor Green
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host "  1. Wait 2-3 minutes for session host to register"
Write-Host "  2. Download Remote Desktop Client"
Write-Host "  3. Connect to workspace: https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct"
Write-Host "  4. Sign in with: $UserEmail"
Write-Host ""
