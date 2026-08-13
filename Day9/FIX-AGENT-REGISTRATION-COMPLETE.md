# RD Agent Registration - Complete Fix Guide

**Date:** 2026-08-13  
**Issue:** Session host VM not appearing in host pool (agent not registered)

---

## Root Cause Analysis

### Problem: No Session Host Visible in Host Pool

**Confirmed Issue:**
- Query to host pool sessionHosts endpoint returned: **0 hosts**
- RD Agent service may be: Stopped, Failed, or Not Installed Properly
- Registration token may be: Expired, Invalid, or Not Passed to Agent

**Why This Happens:**
1. Agent installation completes but service doesn't start
2. Service starts but fails to register with token
3. Token expires before agent initializes
4. Network connectivity issue during registration
5. Agent configuration corrupted

---

## Solution: Complete Agent Reinstallation

### Prerequisites
- VM must be running and accessible via Azure CLI
- Sufficient disk space (at least 500MB)
- Azure credentials with Owner role on subscription

### Steps to Fix

#### OPTION 1: Automated Fix Script (RECOMMENDED)

Run this PowerShell script from your local machine:

```powershell
# File: fix-agent.ps1

Write-Host "AVD Agent Registration Fix" -ForegroundColor Green
Write-Host "=========================" -ForegroundColor Green
Write-Host ""

# Get fresh registration token
Write-Host "Step 1: Generating registration token..." -ForegroundColor Yellow
$expirationTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")

$hostPoolResponse = az desktopvirtualization hostpool update `
    --resource-group dwp-lab-rg `
    --name POOL-FIN-01 `
    --registration-info expiration-time=$expirationTime registration-token-operation=Update `
    -o json | ConvertFrom-Json

$registrationToken = $hostPoolResponse.registrationInfo.registrationToken

if ($registrationToken) {
    Write-Host "✓ Token obtained" -ForegroundColor Green
} else {
    Write-Host "✗ Failed to get token" -ForegroundColor Red
    exit 1
}

# Create installation script for VM
Write-Host "Step 2: Preparing agent installation..." -ForegroundColor Yellow

$vmScript = @"
Write-Host "Installing RD Agent on session host..."
`$token = '$registrationToken'
New-Item -ItemType Directory -Path 'C:\Temp' -Force | Out-Null

# Download Boot Loader
Write-Host "Downloading RD Boot Loader..."
(New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE', 'C:\Temp\RDBootLoader.msi')

# Install Boot Loader
Write-Host "Installing RD Boot Loader..."
Start-Process msiexec.exe -ArgumentList '/i C:\Temp\RDBootLoader.msi /quiet /qn /norestart' -Wait -NoNewWindow

Start-Sleep -Seconds 3

# Download Agent
Write-Host "Downloading RD Agent..."
(New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k', 'C:\Temp\RDAgent.msi')

# Install Agent with token
Write-Host "Installing RD Agent with registration token..."
Start-Process msiexec.exe -ArgumentList '/i C:\Temp\RDAgent.msi /quiet /qn /norestart REGISTRATIONTOKEN="`$token"' -Wait -NoNewWindow

Start-Sleep -Seconds 5

# Start agent service
Write-Host "Starting RD Agent service..."
Get-Service -Name 'RdAgent' -ErrorAction SilentlyContinue | Start-Service -ErrorAction SilentlyContinue

Write-Host "Agent installation completed"
"@

# Execute on VM
Write-Host "Step 3: Installing on session host VM..." -ForegroundColor Yellow

az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts $vmScript

Write-Host ""
Write-Host "Step 4: Waiting for agent to register (2-5 minutes)..." -ForegroundColor Yellow
Write-Host ""

# Check registration status
for ($i = 1; $i -le 30; $i++) {
    Start-Sleep -Seconds 10
    Write-Host "Check #$i - Querying host pool..." -ForegroundColor Gray
    
    $token = (az account get-access-token --query accessToken -o tsv)
    $uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"
    
    $headers = @{"Authorization" = "Bearer $token"}
    $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get -ErrorAction SilentlyContinue
    
    if ($response.value.Count -gt 0) {
        Write-Host ""
        Write-Host "✓ SESSION HOST REGISTERED!" -ForegroundColor Green
        $response.value | ForEach-Object {
            Write-Host "Name: $($_.name.Split('/')[-1])" -ForegroundColor Green
            Write-Host "Status: $($_.properties.status)" -ForegroundColor Green
            Write-Host "Agent Version: $($_.properties.agentVersion)" -ForegroundColor Green
        }
        exit 0
    }
}

Write-Host ""
Write-Host "⚠ Agent did not register within 5 minutes" -ForegroundColor Yellow
Write-Host "This can happen if:" -ForegroundColor Yellow
Write-Host "  1. Network connectivity issues" -ForegroundColor White
Write-Host "  2. Token expired before registration" -ForegroundColor White
Write-Host "  3. VM disk space full" -ForegroundColor White
Write-Host "  4. Antivirus blocking installation" -ForegroundColor White
```

**To run this:**
```powershell
.\fix-agent.ps1
```

---

#### OPTION 2: Manual Steps

If the script doesn't work, follow these manual steps:

**Step 1: Generate Token**
```powershell
$exp = (Get-Date).AddDays(1).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
$hp = az desktopvirtualization hostpool update --resource-group dwp-lab-rg --name POOL-FIN-01 --registration-info expiration-time=$exp registration-token-operation=Update -o json | ConvertFrom-Json
$token = $hp.registrationInfo.registrationToken
Write-Host "Token: $token"
```

**Step 2: Uninstall Old Agent**
```powershell
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-Package -Name '*Remote Desktop*' | Uninstall-Package -Force -ErrorAction SilentlyContinue"
```

**Step 3: Install New Agent**
```powershell
$token = "YOUR_TOKEN_FROM_STEP_1"

$script = @"
New-Item -ItemType Directory -Path 'C:\Temp' -Force | Out-Null

(New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE', 'C:\Temp\RDBootLoader.msi')
Start-Process msiexec.exe -ArgumentList '/i C:\Temp\RDBootLoader.msi /quiet /qn /norestart' -Wait

Start-Sleep -Seconds 3

(New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k', 'C:\Temp\RDAgent.msi')
Start-Process msiexec.exe -ArgumentList '/i C:\Temp\RDAgent.msi /quiet /qn /norestart REGISTRATIONTOKEN="$token"' -Wait

Start-Service -Name 'RdAgent' -ErrorAction SilentlyContinue
"@

az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts $script
```

**Step 4: Verify Registration**
```powershell
$token = (az account get-access-token --query accessToken -o tsv)
$uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"
$headers = @{"Authorization" = "Bearer $token"}
$response = Invoke-RestMethod -Uri $uri -Headers $headers

if ($response.value.Count -gt 0) {
    Write-Host "SUCCESS: Session host registered!" -ForegroundColor Green
    $response.value | Select-Object @{n='Host';e={$_.name.Split('/')[-1]}}, @{n='Status';e={$_.properties.status}}
} else {
    Write-Host "PENDING: No hosts registered yet (wait 2-5 minutes)" -ForegroundColor Yellow
}
```

---

## After Registration

### Expected Behavior
1. **Status Changes**: `Initializing` → `Unavailable` → `Available` (takes 2-5 minutes)
2. **Agent Version**: Should show agent version number (e.g., 1.0.3000.0)
3. **Last Heartbeat**: Should show recent timestamp

### Connection Works When
- Session host status = `Available`
- User has required roles assigned
- Desktop is published to user's workspace

### Next Steps After Agent Registers

1. **Verify User Roles:**
   ```powershell
   az role assignment list --assignee p18@zippyops.in --query "[?contains(scope, 'dwp-lab-rg')]" -o table
   ```

2. **Clear Browser Cache:**
   - Close Remote Desktop Client completely
   - Clear browser cache
   - Restart Remote Desktop Client

3. **Try Connecting:**
   - Go to: https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct
   - Sign in with: p18@zippyops.in
   - Select: FinBridge-Workspace
   - Launch desktop

---

## Troubleshooting if Still Not Working

### Session Host Still Not Registering

**Check VM Event Logs:**
```powershell
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-EventLog -LogName Application -Source '*RDAgent*' -Newest 10"
```

**Check RD Agent Service:**
```powershell
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-Service RdAgent | Select Name, Status, StartType"
```

**Check Agent Installation Files:**
```powershell
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Test-Path 'C:\Program Files\Microsoft RDInfra\RDAgent\RDAgentBootLoader.exe' ; Test-Path 'C:\Program Files\Microsoft RDInfra\RDAgent\RDAgent.exe'"
```

### Still Can't Connect After Registration

**Issue: User Can't See Workspace**
- Solution: Wait 15 minutes for role assignment propagation
- Or: Re-run role assignment script

**Issue: "Access Denied" Error**
- Check user roles again
- Verify scopes are correct (dwp-lab-rg, not dwpai-lab-rg)
- Re-assign roles if needed

**Issue: Desktop Won't Launch**
- Check Application Group is linked to Host Pool
- Verify session host has available capacity (max 5 sessions)
- Check if host pool is Unavailable

---

## Summary

| Step | Action | Status |
|------|--------|--------|
| 1 | Generate registration token | Do this first |
| 2 | Uninstall old agent | If broken |
| 3 | Install new agent with token | Critical |
| 4 | Wait for registration | 2-5 minutes |
| 5 | Verify host appears in pool | Confirm success |
| 6 | Try connecting via AVD Client | Test access |

**Timeline:**
- Token generation: 30 seconds
- Agent installation: 2-3 minutes
- Registration: 2-5 minutes
- **Total: 5-10 minutes for full fix**

---

**Run the automated fix script above and let me know when the session host registers!**
