# Azure Virtual Desktop Provisioning - Quick Start Guide

## 📋 Overview

This folder contains the complete Azure Virtual Desktop (AVD) provisioning toolkit for the **FinBridge Windows 11 Workplace Migration** project. All scripts and documentation are ready for deployment.

---

## 🚀 Quick Start (Automated)

Run the **master orchestration script** to execute all provisioning steps automatically:

```powershell
cd Day9
.\00-run-all-steps.ps1
```

This single script will:
1. Create host pool
2. Create application group
3. Create workspace
4. Deploy session host VM (takes ~10-15 min)
5. Install and register RD Agent
6. Assign user roles
7. Verify deployment

**Total Time:** ~20-25 minutes

---

## 📁 Files Included

### Documentation
| File | Purpose |
|------|---------|
| `AVD-Provisioning-Guide.md` | Comprehensive provisioning documentation |
| `README.md` | This quick start guide |
| `avd-deployment-config.json` | Configuration and settings reference |

### Automation Scripts
| Script | Purpose |
|--------|---------|
| `00-run-all-steps.ps1` | **Master script - Run this first** |
| `01-create-host-pool.ps1` | Creates POOL-FIN-01 |
| `02-create-app-group.ps1` | Creates FinBridge-DAG |
| `03-create-workspace.ps1` | Creates FinBridge-Workspace |
| `04-deploy-session-host.ps1` | Deploys AVD-HOST-01 VM |
| `05-configure-session-host.ps1` | Installs RD Agent & registers |
| `06-assign-user-roles.ps1` | Assigns roles to users |
| `07-verify-deployment.ps1` | Verifies all components |

---

## 📖 Manual Step-by-Step Execution

If you prefer to run steps individually:

```powershell
# Step 1: Create host pool
.\01-create-host-pool.ps1

# Step 2: Create application group
.\02-create-app-group.ps1

# Step 3: Create workspace
.\03-create-workspace.ps1

# Step 4: Deploy VM (takes 10-15 minutes)
.\04-deploy-session-host.ps1

# Wait 5 minutes for VM to initialize...

# Step 5: Configure session host and install RD Agent
.\05-configure-session-host.ps1

# Wait 2-3 minutes for agent to register...

# Step 6: Assign user roles
.\06-assign-user-roles.ps1

# Step 7: Verify deployment
.\07-verify-deployment.ps1
```

---

## 🔑 Credentials

### Admin Access (Session Host OS)
```
Username: avdadmin
Password: AVD2024Pass!
Usage: Maintenance and troubleshooting only
```

### User Access (AVD Client)
```
Account: p18@zippyops.in
Password: Use existing Azure AD credentials
Usage: End user access to published desktop
```

---

## 🌐 Connection Methods

### Method 1: Remote Desktop Client (Recommended)
1. Download Remote Desktop Client from Microsoft
2. Add workspace: `https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct`
3. Sign in with: `p18@zippyops.in`
4. Subscribe to: `FinBridge-Workspace`
5. Launch the published desktop

### Method 2: Direct RDP Connection
1. Open Remote Desktop Connection
2. Enter: `AVD-HOST-01` (or public IP)
3. Username: `avdadmin` or `p18@zippyops.in` (with Entra ID auth)
4. Password: See credentials above

### Method 3: Azure Portal
1. Go to: https://portal.azure.com
2. Navigate to: Virtual Machines → AVD-HOST-01
3. Click: "Connect" → "Bastion" or "RDP"

---

## ✅ Deployment Checklist

- [ ] Azure CLI installed and authenticated
- [ ] PowerShell 7.0+ available
- [ ] Sufficient Azure permissions (Owner or Contributor)
- [ ] Internet connectivity for downloads
- [ ] Read `AVD-Provisioning-Guide.md` for detailed steps
- [ ] Run `00-run-all-steps.ps1` or individual scripts
- [ ] Verify with `07-verify-deployment.ps1`
- [ ] Wait 5-10 minutes for session host to show "Available"

---

## 🔍 Verification Steps

After deployment, verify your environment:

```powershell
# Run the verification script
.\07-verify-deployment.ps1

# Check host pool status
az desktopvirtualization hostpool show --resource-group dwp-lab-rg --name POOL-FIN-01

# Check VM status
az vm show --resource-group dwp-lab-rg --name AVD-HOST-01 --query "{Status: powerState, Provisioning: provisioningState}"

# Check user role assignments
az role assignment list --assignee "p18@zippyops.in"
```

---

## 🐛 Troubleshooting

### Session host not appearing in host pool
- Wait 2-5 minutes for agent registration
- Check agent installation logs on VM
- Verify registration token is valid (24-hour expiration)

### User cannot connect
- Verify both roles assigned to user account
- Check Azure AD connectivity
- Wait 15 minutes for role propagation

### RDP connection fails
- Verify NSG allows inbound port 3389
- Check if VM is powered on
- Verify public IP or DNS is correct

See `AVD-Provisioning-Guide.md` for detailed troubleshooting.

---

## 📊 Environment Details

| Property | Value |
|----------|-------|
| **Subscription** | a6ef000d-c479-4e39-bc3c-090bfa19f447 |
| **Resource Group** | dwp-lab-rg |
| **Region** | Central US |
| **Tenant** | zippyops.in |
| **Host Pool** | POOL-FIN-01 (Pooled, Breadth-First) |
| **Session Host** | AVD-HOST-01 (Standard_B2ms) |
| **Max Sessions** | 5 per host |
| **OS** | Windows 11 23H2 (AVD optimized) |
| **Security** | Trusted Launch + Secure Boot + vTPM |

---

## 📝 Notes

- **Do not share credentials** - Store `avdadmin` password securely
- **Role propagation** - User roles may take 15 minutes to fully propagate
- **Agent registration** - Session host appears in pool after 2-5 minutes
- **Production ready** - This deployment includes enterprise security features
- **Cost** - Monitor Azure costs; Standard_B2ms is billable 24/7

---

## 📞 Support

- **Azure Virtual Desktop Docs:** https://learn.microsoft.com/en-us/azure/virtual-desktop/
- **Troubleshooting:** See `AVD-Provisioning-Guide.md`
- **Azure Support:** Create support ticket in Azure Portal

---

## 📄 Document Info

- **Created:** 2026-08-13
- **Project:** FinBridge Windows 11 Workplace Migration
- **Environment:** Production
- **Status:** Ready for Deployment

---

**Last Updated:** 2026-08-13  
**Version:** 1.0
