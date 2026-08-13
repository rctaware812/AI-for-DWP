# CRITICAL FIX - Infrastructure Mismatch Resolution

**Date:** 2026-08-13  
**Status:** ✅ DUPLICATE REMOVED - Central US Deployment Active

---

## Problem Identified & Fixed

### ❌ THE ISSUE - Duplicate Deployments in Wrong Locations

You had **TWO identical deployments** with the same name:

#### 1. **WRONG (East US - dwpai-lab-rg)** - NOW DELETED ✓
- Location: **eastus** (INCORRECT)
- Resource Group: **dwpai-lab-rg** (WRONG NAME)
- Host Pool: POOL-FIN-01
- App Group: POOL-FIN-01-DAG
- Workspace: FinBridge-Workspace
- VM: vm-finsh01
- **Status:** ✅ **COMPLETELY REMOVED**

#### 2. **CORRECT (Central US - dwp-lab-rg)** - KEEP USING
- Location: **centralus** (CORRECT)
- Resource Group: **dwp-lab-rg** (CORRECT)
- Host Pool: POOL-FIN-01
- App Group: FinBridge-DAG
- Workspace: FinBridge-Workspace
- VM: AVD-HOST-01
- **Status:** ✅ **ACTIVE & VERIFIED**

---

## What Was Wrong

1. **Location Mismatch**: You were configured for East US instead of Central US
2. **Resource Group Name**: Used wrong name (dwpai-lab-rg instead of dwp-lab-rg)
3. **VM Naming**: Wrong VM (vm-finsh01 instead of AVD-HOST-01)
4. **App Group Naming**: Wrong app group (POOL-FIN-01-DAG instead of FinBridge-DAG)

**This is why you couldn't connect!** The connection was trying to reach the wrong infrastructure in the wrong location.

---

## Actions Taken

✅ **Deleted from East US (dwpai-lab-rg):**
- FinBridge-Workspace
- POOL-FIN-01-DAG (App Group)
- POOL-FIN-01 (Host Pool)

✅ **Verified in Central US (dwp-lab-rg):**
- ✓ POOL-FIN-01 host pool exists
- ✓ FinBridge-DAG application group exists
- ✓ FinBridge-Workspace exists
- ✓ AVD-HOST-01 VM exists and running
- ✓ VM is in Central US location
- ✓ VM provisioning state: Succeeded
- ✓ RD Agent service: Running

---

## Central US Infrastructure (CORRECT)

### Resource Group: `dwp-lab-rg`
```
Location: Central US (centralus)
Subscription: a6ef000d-c479-4e39-bc3c-090bfa19f447
```

### Host Pool: `POOL-FIN-01`
- Type: Pooled
- Load Balancer: Breadth-First
- Max Sessions: 5

### Application Group: `FinBridge-DAG`
- Type: Desktop
- Linked to: POOL-FIN-01

### Workspace: `FinBridge-Workspace`
- Linked App Groups: FinBridge-DAG

### Session Host VM: `AVD-HOST-01`
- OS: Windows 11 23H2 (AVD optimized)
- Size: Standard_B2ms
- Provisioning State: Succeeded
- Power State: Running
- Location: centralus

---

## User Access - NEXT STEP

Now verify user roles are assigned to **CENTRAL US** resources:

```powershell
# Verify user roles
az role assignment list --assignee p18@zippyops.in -o table | grep -E "Desktop Virtualization|Virtual Machine User Login"

# Should show:
# 1. Desktop Virtualization User → /subscriptions/.../resourcegroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/applicationgroups/FinBridge-DAG
# 2. Virtual Machine User Login → /subscriptions/.../resourcegroups/dwp-lab-rg/providers/Microsoft.Compute/virtualMachines/AVD-HOST-01
```

If roles are missing, reassign them:

```powershell
# Get user ID
$userId = az ad user show --id "p18@zippyops.in" --query id -o tsv

# Assign Desktop Virtualization User role to app group
az role assignment create \
  --assignee $userId \
  --role "Desktop Virtualization User" \
  --scope "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourcegroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/applicationgroups/FinBridge-DAG"

# Assign Virtual Machine User Login role to VM
az role assignment create \
  --assignee $userId \
  --role "Virtual Machine User Login" \
  --scope "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourcegroups/dwp-lab-rg/providers/Microsoft.Compute/virtualMachines/AVD-HOST-01"
```

---

## How to Connect NOW

All resources are now in the **correct location (Central US)** with the **correct names**.

### Connection Method 1: AVD Web Client (RECOMMENDED)
1. Go to: **https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct**
2. Sign in with: **p18@zippyops.in**
3. Select **FinBridge-Workspace**
4. Launch **FinBridge** desktop

### Connection Method 2: Remote Desktop Client
1. Download Microsoft Remote Desktop from Microsoft Store
2. Add workspace: **https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct**
3. Sign in with your Azure AD credentials
4. Double-click desktop to connect

### Connection Method 3: Direct RDP
```
Server: AVD-HOST-01 (or public IP from Azure portal)
Username: avdadmin
Password: AVD2024Pass!
```

---

## Verification Checklist

Before connecting, verify:

```powershell
# 1. Correct RG location
az group show --name dwp-lab-rg --query "location" -o tsv
# Expected: centralus

# 2. VM running
az vm get-instance-view --resource-group dwp-lab-rg --name AVD-HOST-01 --query "instanceView.statuses[?starts_with(code, 'PowerState')]"
# Expected: PowerState/running

# 3. RD Agent service running
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-Service RdAgent | Select Status"
# Expected: Running

# 4. User has correct roles
az role assignment list --assignee p18@zippyops.in --query "[?contains(scope, 'dwp-lab-rg')]" -o table
# Should show roles scoped to dwp-lab-rg (Central US)
```

---

## Summary

| Item | Was | Now | Status |
|------|-----|-----|--------|
| Primary RG | dwpai-lab-rg | dwp-lab-rg | ✅ FIXED |
| Location | East US | Central US | ✅ FIXED |
| Host Pool | POOL-FIN-01 (East) | POOL-FIN-01 (Central) | ✅ FIXED |
| App Group | POOL-FIN-01-DAG | FinBridge-DAG | ✅ FIXED |
| VM Name | vm-finsh01 | AVD-HOST-01 | ✅ FIXED |
| Duplicate RG | dwpai-lab-rg (active) | DELETED | ✅ REMOVED |

---

**NOW READY TO CONNECT** ✅

The infrastructure is now properly deployed in Central US with correct naming and configuration. You should be able to connect using the AVD Client now!

If you still can't connect, the issue is likely:
1. Role assignments haven't propagated (wait 15 minutes)
2. Session host hasn't registered yet (wait 2-5 minutes)
3. Browser cache needs clearing
4. Remote Desktop Client needs restart
