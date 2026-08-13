# ============================================================================
# Script: 06-assign-user-roles.ps1
# Purpose: Assign Azure roles to user for AVD and VM access
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Assigns required roles to user for AVD and direct VM access.

.DESCRIPTION
Assigns two roles to enable complete access:
1. Desktop Virtualization User - for AVD client access
2. Virtual Machine User Login - for direct RDP access

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER UserEmail
The user email (UPN) to grant access

.PARAMETER AppGroupName
The name of the application group

.PARAMETER VMName
The name of the session host VM

.PARAMETER SubscriptionId
The Azure subscription ID

.EXAMPLE
.\06-assign-user-roles.ps1 -ResourceGroup "dwp-lab-rg" -UserEmail "p18@zippyops.in" `
    -AppGroupName "FinBridge-DAG" -VMName "AVD-HOST-01" `
    -SubscriptionId "a6ef000d-c479-4e39-bc3c-090bfa19f447"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$UserEmail = "p18@zippyops.in",
    
    [Parameter(Mandatory = $true)]
    [string]$AppGroupName = "FinBridge-DAG",
    
    [Parameter(Mandatory = $true)]
    [string]$VMName = "AVD-HOST-01",
    
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId = "a6ef000d-c479-4e39-bc3c-090bfa19f447"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "Assigning User Roles" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

try {
    Write-Host "Parameters:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  User Email: $UserEmail"
    Write-Host "  App Group: $AppGroupName"
    Write-Host "  VM Name: $VMName"
    Write-Host ""
    
    # Step 1: Get user object ID
    Write-Host "Step 1: Looking up user in Azure AD..." -ForegroundColor Cyan
    
    $userId = az ad user show --id $UserEmail --query id -o tsv
    
    if (-not $userId) {
        throw "User '$UserEmail' not found in Azure AD"
    }
    
    Write-Host "✓ User found: $userId" -ForegroundColor Green
    Write-Host ""
    
    # Step 2: Assign Desktop Virtualization User role
    Write-Host "Step 2: Assigning Desktop Virtualization User role..." -ForegroundColor Cyan
    
    $appGroupScope = "/subscriptions/$SubscriptionId/resourcegroups/$ResourceGroup/providers/Microsoft.DesktopVirtualization/applicationgroups/$AppGroupName"
    
    $role1 = az role assignment create `
        --assignee $userId `
        --role "Desktop Virtualization User" `
        --scope $appGroupScope `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ Desktop Virtualization User role assigned" -ForegroundColor Green
    Write-Host "  Scope: Application Group ($AppGroupName)" -ForegroundColor Gray
    Write-Host ""
    
    # Step 3: Assign Virtual Machine User Login role
    Write-Host "Step 3: Assigning Virtual Machine User Login role..." -ForegroundColor Cyan
    
    $vmScope = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Compute/virtualMachines/$VMName"
    
    $role2 = az role assignment create `
        --assignee $userId `
        --role "Virtual Machine User Login" `
        --scope $vmScope `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ Virtual Machine User Login role assigned" -ForegroundColor Green
    Write-Host "  Scope: Virtual Machine ($VMName)" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "Role Assignment Summary" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "User: $UserEmail" -ForegroundColor Green
    Write-Host ""
    Write-Host "Assigned Roles:"
    Write-Host "  1. Desktop Virtualization User"
    Write-Host "     Purpose: Access published desktop via AVD client"
    Write-Host "     Scope: $AppGroupName"
    Write-Host ""
    Write-Host "  2. Virtual Machine User Login"
    Write-Host "     Purpose: Direct RDP connection to session host"
    Write-Host "     Scope: $VMName"
    Write-Host ""
    
    Write-Host "✓ Role assignment completed successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next step: Run 07-verify-deployment.ps1"
}
catch {
    Write-Host "✗ Error assigning roles: $_" -ForegroundColor Red
    exit 1
}
