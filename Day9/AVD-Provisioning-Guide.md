# Azure Virtual Desktop (AVD) Provisioning Guide
## Windows 11 Multi-Session Enterprise Deployment

**Date:** 2026-08-13  
**Project:** FinBridge Windows 11 Workplace Migration  
**Environment:** Production  
**Region:** Central US

---

## Table of Contents
1. [Executive Summary](#executive-summary)
2. [Architecture Overview](#architecture-overview)
3. [Prerequisites](#prerequisites)
4. [Deployment Steps](#deployment-steps)
5. [Configuration Details](#configuration-details)
6. [Verification Checklist](#verification-checklist)
7. [User Access & Credentials](#user-access--credentials)
8. [Troubleshooting](#troubleshooting)

---

## Executive Summary

This document outlines the complete provisioning of an Azure Virtual Desktop environment for the Windows 11 multi-session workplace migration project. The deployment includes:

- **Host Pool:** POOL-FIN-01 (Pooled with Breadth-First load balancing)
- **Application Group:** FinBridge-DAG (Desktop type)
- **Workspace:** FinBridge-Workspace
- **Session Host:** AVD-HOST-01 (Windows 11 23H2, Standard_B2ms with Trusted Launch)
- **Identity:** Microsoft Entra ID (no on-premises AD dependency)
- **Security:** Trusted Launch, Secure Boot, vTPM enabled

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                  FinBridge-Workspace                    │
│             (Published Desktop Experience)              │
└────────────────────┬────────────────────────────────────┘
                     │
        ┌────────────┴────────────┐
        │                         │
┌───────▼────────────┐   ┌────────▼──────────────┐
│  FinBridge-DAG     │   │  User Assignments     │
│  (App Group)       │   │  Desktop Virt User    │
│  - Desktop Type    │   │  VM User Login        │
└────────┬───────────┘   └──────────────────────┘
         │
    ┌────▼────────────────────────────────┐
    │     POOL-FIN-01 (Host Pool)         │
    │  - Pooled deployment model          │
    │  - Breadth-First load balancing     │
    │  - Max 5 sessions per host          │
    └────┬─────────────────────────────────┘
         │
    ┌────▼──────────────────────────────┐
    │    AVD-HOST-01 (Session Host)     │
    │  - Windows 11 23H2 (AVD optimized)│
    │  - Standard_B2ms size             │
    │  - Trusted Launch enabled         │
    │  - Entra ID joined                │
    │  - RD Agent registered            │
    └───────────────────────────────────┘
```

---

## Prerequisites

### Azure Environment
- **Subscription ID:** a6ef000d-c479-4e39-bc3c-090bfa19f447
- **Resource Group:** dwp-lab-rg (Central US)
- **Required Role:** Owner or Contributor on subscription
- **Azure CLI:** Installed and authenticated

### Software Requirements
- Azure CLI 2.40+
- PowerShell 7.0+
- Internet connectivity for image download and agent installation

### Tenant Information
- **Microsoft 365 Tenant:** zippyops.in
- **User Account:** p18@zippyops.in
- **Entra ID:** Primary identity provider (no hybrid AD)

---

## Deployment Steps

### Phase 1: Infrastructure Setup

#### Step 1: Create Host Pool
```powershell
az desktopvirtualization hostpool create \
  --resource-group dwp-lab-rg \
  --name POOL-FIN-01 \
  --location centralus \
  --host-pool-type Pooled \
  --load-balancer-type BreadthFirst \
  --max-session-limit 5 \
  --preferred-app-group-type Desktop
```

**Outcome:** Host pool configured for balanced load distribution across session hosts with maximum 5 concurrent sessions per host.

#### Step 2: Create Application Group
```powershell
az desktopvirtualization applicationgroup create \
  --resource-group dwp-lab-rg \
  --name FinBridge-DAG \
  --location centralus \
  --host-pool-arm-path "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourcegroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01" \
  --application-group-type Desktop
```

**Outcome:** Desktop application group created and linked to the host pool.

#### Step 3: Create Workspace
```powershell
az desktopvirtualization workspace create \
  --resource-group dwp-lab-rg \
  --name FinBridge-Workspace \
  --location centralus \
  --application-group-references "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourcegroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/applicationgroups/FinBridge-DAG"
```

**Outcome:** Workspace created and registered with the application group for user feed publication.

### Phase 2: Session Host Deployment

#### Step 4: Deploy Session Host VM
```powershell
az vm create \
  --resource-group dwp-lab-rg \
  --name AVD-HOST-01 \
  --image MicrosoftWindowsDesktop:windows-11:win11-23h2-avd:latest \
  --size Standard_B2ms \
  --location centralus \
  --admin-username avdadmin \
  --generate-ssh-keys \
  --security-type TrustedLaunch \
  --enable-secure-boot \
  --enable-vtpm \
  --nsg-rule NONE \
  --public-ip-sku Standard \
  --os-disk-size-gb 128
```

**Parameters Explained:**
- **Image:** Windows 11 23H2 with AVD optimizations pre-installed
- **Size:** Standard_B2ms (2 vCPU, 4GB RAM, optimal for multi-session)
- **Security Type:** TrustedLaunch for hardware-based security
- **Secure Boot:** Enabled to prevent unsigned code execution
- **vTPM:** Virtual Trusted Platform Module for attestation
- **OS Disk:** 128GB for Windows 11 + AVD agent + profiles

**Outcome:** VM provisioned with enterprise security hardening.

### Phase 3: Agent Registration

#### Step 5: Generate Registration Token
```powershell
$expireTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("o")
az desktopvirtualization hostpool update \
  --resource-group dwp-lab-rg \
  --name POOL-FIN-01 \
  --registration-info registration-token-operation=Update expiration-time=$expireTime
```

**Outcome:** Registration token generated (valid for 24 hours) for session host authentication.

#### Step 6: Install and Register RD Agent
```powershell
# Token is embedded in the agent installation command
$token = '<registration-token-from-step-5>'

az vm run-command invoke \
  --resource-group dwp-lab-rg \
  --name AVD-HOST-01 \
  --command-id RunPowerShellScript \
  --scripts @'
# Download and install RD Session Host Agent
$url = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k'
$agent = Join-Path $env:TEMP 'RDAgent.msi'

(New-Object Net.WebClient).DownloadFile($url, $agent)
cmd /c msiexec /i $agent /quiet /qn /norestart REGISTRATIONTOKEN='$token'
'@
```

**Outcome:** RD Agent installed and automatically registered with POOL-FIN-01.

### Phase 4: Access Control Configuration

#### Step 7: Assign User Roles
```powershell
# Get user object ID
$userId = az ad user show --id "p18@zippyops.in" --query id -o tsv

# Role 1: Desktop Virtualization User (AVD Client Access)
az role assignment create \
  --assignee $userId \
  --role "Desktop Virtualization User" \
  --scope "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourcegroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/applicationgroups/FinBridge-DAG"

# Role 2: Virtual Machine User Login (Direct RDP)
az role assignment create \
  --assignee $userId \
  --role "Virtual Machine User Login" \
  --scope "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.Compute/virtualMachines/AVD-HOST-01"
```

**Roles Assigned:**
- **Desktop Virtualization User:** Authorizes connecting through AVD client to published desktop
- **Virtual Machine User Login:** Authorizes direct RDP connection to session host

---

## Configuration Details

### Host Pool Configuration
```json
{
  "name": "POOL-FIN-01",
  "type": "Pooled",
  "loadBalancerType": "BreadthFirst",
  "maxSessionLimit": 5,
  "location": "Central US",
  "customRdpProperty": "drivestoredirect:s:;usbdevicestoredirect:s:;redirectclipboard:i:0;..."
}
```

### Session Host Specifications
```json
{
  "name": "AVD-HOST-01",
  "vmSize": "Standard_B2ms",
  "osType": "Windows",
  "osVersion": "Windows 11 Enterprise Multi-session (23H2)",
  "securityFeatures": {
    "trustedLaunch": true,
    "secureBoot": true,
    "vTPM": true
  },
  "identity": "Entra ID joined",
  "osProfile": {
    "adminUsername": "avdadmin",
    "computerName": "AVD-HOST-01"
  }
}
```

### Network Configuration
- **NSG Rules:** Minimal (NONE) - Allow RDP 3389 from gateway
- **Public IP:** Standard SKU
- **Load Balancer:** Breadth-First (distributes new connections to host with fewest sessions)

---

## Verification Checklist

### ✅ Infrastructure Verification
- [ ] Host Pool (POOL-FIN-01) exists and shows "Ready"
- [ ] Application Group (FinBridge-DAG) is registered to workspace
- [ ] Workspace (FinBridge-Workspace) is accessible

### ✅ Session Host Verification
- [ ] VM (AVD-HOST-01) shows Provisioning State = "Succeeded"
- [ ] VM is powered on and responsive
- [ ] OS Type: Windows 11 Enterprise Multi-session
- [ ] Security features enabled (Trusted Launch, Secure Boot, vTPM)

### ✅ Agent Verification
- [ ] RD Agent installed on session host
- [ ] Agent registered with POOL-FIN-01 (status = "Available")
- [ ] Last heartbeat within last 5 minutes
- [ ] Agent version is current

### ✅ User Access Verification
- [ ] p18@zippyops.in has "Desktop Virtualization User" role
- [ ] p18@zippyops.in has "Virtual Machine User Login" role
- [ ] User can authenticate to Azure Portal
- [ ] User can launch Remote Desktop client

### ✅ Connectivity Verification
- [ ] Port 3389 (RDP) open from client networks
- [ ] AVD Gateway accessible from client location
- [ ] Web feed URL (rdweb.wvd.microsoft.com) accessible

---

## User Access & Credentials

### Admin Account
| Property | Value |
|----------|-------|
| **Username** | avdadmin |
| **Password** | AVD2024Pass! |
| **Usage** | Session host OS access (troubleshooting, maintenance) |

### User Account
| Property | Value |
|----------|-------|
| **Username** | p18@zippyops.in |
| **Password** | [User's existing Azure AD password] |
| **Access Method 1** | Remote Desktop Client → FinBridge-Workspace |
| **Access Method 2** | Direct RDP to AVD-HOST-01 (Entra ID auth) |

### Connection URLs
- **Web Access:** https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct
- **Web Portal:** https://portal.azure.com

---

## Troubleshooting

### Session Host Not Appearing in Host Pool

**Problem:** Session host doesn't show in host pool after 5-10 minutes.

**Solutions:**
1. Verify registration token is valid and not expired
2. Check RD Agent installation logs on VM:
   ```powershell
   Get-EventLog -LogName Application -Source "Remote Desktop Agent" -Newest 10
   ```
3. Verify VM can reach RD Broker URI from registration token
4. Re-run agent installation with new registration token

### User Cannot Connect

**Problem:** User sees "Access Denied" when attempting to connect.

**Solutions:**
1. Verify both roles are assigned to user account
2. Check role assignment scope (must be on app group and VM)
3. Ensure user is member of correct Entra ID tenant
4. Wait 15 minutes for role assignment propagation

### RDP Connection Fails

**Problem:** "Cannot connect to remote computer" error.

**Solutions:**
1. Verify NSG allows inbound port 3389
2. Check if VM is powered on: `az vm start --resource-group dwp-lab-rg --name AVD-HOST-01`
3. Verify public IP or DNS name is correct
4. Check RDP listener service: `Get-NetTCPConnection -LocalPort 3389`

### Agent Installation Fails

**Problem:** RD Agent MSI installation exits with error code.

**Solutions:**
1. Check Windows Update status on VM (may block installation)
2. Verify disk space is available (at least 5GB free)
3. Ensure registration token hasn't expired
4. Review detailed installation log:
   ```powershell
   Get-Content "$env:TEMP\RDAgent_install.log"
   ```

---

## Rollback Procedure

To remove the entire deployment:

```powershell
# Delete workspace (removes app group references)
az desktopvirtualization workspace delete \
  --resource-group dwp-lab-rg \
  --name FinBridge-Workspace

# Delete application group
az desktopvirtualization applicationgroup delete \
  --resource-group dwp-lab-rg \
  --name FinBridge-DAG

# Delete host pool
az desktopvirtualization hostpool delete \
  --resource-group dwp-lab-rg \
  --name POOL-FIN-01

# Delete VM
az vm delete \
  --resource-group dwp-lab-rg \
  --name AVD-HOST-01 \
  --yes
```

---

## Support & Documentation

- **Azure Virtual Desktop Docs:** https://learn.microsoft.com/en-us/azure/virtual-desktop/
- **AVD Agent Troubleshooting:** https://learn.microsoft.com/en-us/azure/virtual-desktop/troubleshoot-agent
- **Trusted Launch:** https://aka.ms/TrustedLaunch
- **Azure CLI AVD Commands:** https://learn.microsoft.com/en-us/cli/azure/desktopvirtualization

---

**Document Version:** 1.0  
**Last Updated:** 2026-08-13  
**Next Review:** 2026-08-20
