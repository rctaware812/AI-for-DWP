# ============================================================================
# Script: 01-create-host-pool.ps1
# Purpose: Create AVD Host Pool with Breadth-First load balancing
# Author: AVD Provisioning Automation
# Date: 2026-08-13
# ============================================================================

<#
.SYNOPSIS
Creates an Azure Virtual Desktop host pool for pooled deployment.

.DESCRIPTION
Deploys a pooled host pool (POOL-FIN-01) with breadth-first load balancing
and max session limit of 5 users per host.

.PARAMETER ResourceGroup
The Azure resource group name

.PARAMETER HostPoolName
The name of the host pool to create

.PARAMETER Location
The Azure region (e.g., centralus)

.EXAMPLE
.\01-create-host-pool.ps1 -ResourceGroup "dwp-lab-rg" -HostPoolName "POOL-FIN-01" -Location "centralus"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup = "dwp-lab-rg",
    
    [Parameter(Mandatory = $true)]
    [string]$HostPoolName = "POOL-FIN-01",
    
    [Parameter(Mandatory = $true)]
    [string]$Location = "centralus"
)

# Enable error handling
$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "Creating AVD Host Pool" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

try {
    Write-Host "Parameters:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  Host Pool Name: $HostPoolName"
    Write-Host "  Location: $Location"
    Write-Host ""
    
    Write-Host "Creating host pool..." -ForegroundColor Cyan
    
    $hostPool = az desktopvirtualization hostpool create `
        --resource-group $ResourceGroup `
        --name $HostPoolName `
        --location $Location `
        --host-pool-type Pooled `
        --load-balancer-type BreadthFirst `
        --max-session-limit 5 `
        --preferred-app-group-type Desktop `
        --output json | ConvertFrom-Json
    
    Write-Host "✓ Host pool created successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "Host Pool Details:"
    Write-Host "  Name: $($hostPool.name)"
    Write-Host "  Type: $($hostPool.hostPoolType)"
    Write-Host "  Load Balancer: $($hostPool.loadBalancerType)"
    Write-Host "  Max Sessions: $($hostPool.maxSessionLimit)"
    Write-Host "  ID: $($hostPool.id)"
    Write-Host ""
    
    Write-Host "Host pool creation completed successfully!" -ForegroundColor Green
}
catch {
    Write-Host "✗ Error creating host pool: $_" -ForegroundColor Red
    exit 1
}
