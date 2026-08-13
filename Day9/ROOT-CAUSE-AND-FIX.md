# CRITICAL FIX: SESSION HOST NOT APPEARING IN POOL

**Date:** 2026-08-13  
**Root Cause Identified:** ✅ RD Agent Service is Stopped
**Status:** FIX IN PROGRESS

---

## Root Cause Analysis

### Problem Confirmed:
- ✓ Host Pool exists: POOL-FIN-01
- ✓ Application Group exists: FinBridge-DAG
- ✓ Workspace exists: FinBridge-Workspace
- ✓ VM exists: AVD-HOST-01 (Running)
- ❌ **RD AGENT SERVICE: STOPPED** (Status Code: 4 = Stopped)
- ❌ **Session host NOT appearing in pool**

### Why Agent is Stopped:
1. Agent was installed but service failed to start or crashed
2. Registration token may have expired
3. Agent cannot connect to AVD infrastructure
4. Service crashed due to configuration error

---

## Immediate Fix Required

### The Solution: Reinstall Agent with Fresh Token

**Steps to Execute (Run these commands manually in PowerShell):**

#### Step 1: Generate Fresh Registration Token
```powershell
$expireTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("o")
$hostPoolInfo = az desktopvirtualization hostpool update `
    --resource-group dwp-lab-rg `
    --name POOL-FIN-01 `
    --registration-info registration-token-operation=Update expiration-time=$expireTime `
    --output json | ConvertFrom-Json

$registrationToken = $hostPoolInfo.registrationInfo.token
Write-Host "Token generated: $($hostPoolInfo.registrationInfo.expirationTime)"
```

#### Step 2: Execute Fix Script on VM
```powershell
$fixScript = @'
# Stop old services
Stop-Service RdAgent -ErrorAction SilentlyContinue -Force
Stop-Service RDAgentBootLoader -ErrorAction SilentlyContinue -Force
Start-Sleep 2

# Download installers
$ProgressPreference = 'SilentlyContinue'
$bootUrl = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE'
$agentUrl = 'https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k'
$bootPath = 'C:\temp\RDAgentBootLoader.msi'
$agentPath = 'C:\temp\RDAgent.msi'

# Ensure temp directory
New-Item -ItemType Directory -Force -Path 'C:\temp' | Out-Null

Write-Output 'Downloading Boot Loader...'
(New-Object Net.WebClient).DownloadFile($bootUrl, $bootPath)

Write-Output 'Downloading Agent...'
(New-Object Net.WebClient).DownloadFile($agentUrl, $agentPath)

Write-Output 'Installing Boot Loader...'
cmd /c msiexec /i $bootPath /quiet /qn /norestart

Write-Output 'Waiting for boot loader...'
Start-Sleep 5

Write-Output 'Installing Agent with fresh token...'
cmd /c msiexec /i $agentPath /quiet /qn /norestart REGISTRATIONTOKEN='PLACEHOLDER_TOKEN'

Write-Output 'Waiting for services to start...'
Start-Sleep 10

Get-Service RdAgent, RDAgentBootLoader -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType
'@

# Replace placeholder with actual token
$fixScript = $fixScript.Replace('PLACEHOLDER_TOKEN', $registrationToken)

az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts $fixScript `
    --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | ForEach-Object {
        Write-Host $_.message -ForegroundColor Cyan
    }
```

#### Step 3: Verify Services Running
```powershell
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-Service RdAgent | Select-Object Name, Status, StartType | ConvertTo-Json" `
    --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | Select-Object -ExpandProperty message
```

#### Step 4: Check Session Host in Pool (Wait 2-5 minutes)
```powershell
$token = az account get-access-token --query accessToken -o tsv
$uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"

$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
Write-Host "Session Hosts in Pool: $($response.value.Count)"
$response.value | ForEach-Object {
    $hostName = $_.name.Split('/')[-1]
    Write-Host "Host: $hostName"
    Write-Host "  Status: $($_.properties.status)"
    Write-Host "  Last Heartbeat: $($_.properties.lastHeartBeat)"
}
```

---

## Alternative: Complete Reinstall

If the above doesn't work, completely uninstall and reinstall:

```powershell
# Uninstall completely
$uninstallScript = @'
Get-ChildItem -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall" | 
    Where-Object { (Get-ItemProperty $_).DisplayName -match "Remote Desktop" } | 
    ForEach-Object {
        $uninstallString = (Get-ItemProperty $_).UninstallString
        Write-Output "Uninstalling: $(Get-ItemProperty $_ | Select-Object -ExpandProperty DisplayName)"
        cmd /c $uninstallString /quiet /qn /norestart
    }

Start-Sleep 5
Write-Output "Uninstall complete"
'@

az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts $uninstallScript `
    --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | Select-Object -ExpandProperty message
```

---

## Expected Timeline

| Time | Event | Status |
|------|-------|--------|
| T+0m | Run installation script | ⏳ In Progress |
| T+2m | Services should auto-start | 👀 Monitor |
| T+5m | Session host should appear | 👀 Monitor |
| T+10m | Connection should be possible | ✅ Try connecting |

---

## Why This Happens

1. **Initial Installation:** Agent was installed with likely an expired or problematic token
2. **Service Startup:** Agent service failed to start or crashed during registration attempt
3. **No Registration:** Without running agent, no heartbeat sent to AVD service
4. **Host Pool Empty:** AVD infrastructure shows no available session hosts

---

## What the Fix Does

1. **Generates Fresh Token:** 24-hour validity token for registration
2. **Stops Old Services:** Prevents conflicts with old installation
3. **Installs Fresh Agent:** Downloads and installs both Boot Loader and Agent MSIs
4. **Embeds Token:** Passes token directly to MSI during installation
5. **Auto-Starts Services:** Services automatically start after installation
6. **Registers with Pool:** Agent connects to POOL-FIN-01 and begins heartbeat

---

## Verification After Fix

### Expected Result - Session Host Should Appear:
```
Host: POOL-FIN-01/AVD-HOST-01
  Status: Available
  Last Heartbeat: [current timestamp]
  Agent Version: [version number]
```

### User Can Then:
1. Sign in to AVD Client
2. Subscribe to FinBridge-Workspace
3. Launch FinBridge desktop
4. Connect successfully

---

## If Still Not Working

### Additional Diagnostics to Run:

```powershell
# Check Windows Event Viewer for RDAgent errors
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts @'
Get-EventLog -LogName System -Source "*RD*" -Newest 10 -ErrorAction SilentlyContinue | 
    Select-Object TimeGenerated, EventID, Message | Format-Table
'@ `
    --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | Select-Object -ExpandProperty message

# Check for registration state file
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts @'
if (Test-Path "C:\ProgramData\Microsoft\RDInfraAgent\AgentRegistrationState.json") {
    Get-Content "C:\ProgramData\Microsoft\RDInfraAgent\AgentRegistrationState.json" | ConvertFrom-Json
} else {
    "Registration state file not found"
}
'@ `
    --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | Select-Object -ExpandProperty message

# Check VM connectivity to Microsoft services
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts @'
Write-Output "Testing connectivity to AVD services..."
Test-NetConnection -ComputerName "query.prod.cms.rt.microsoft.com" -Port 443 | Select-Object ComputerName, TcpTestSucceeded, PingSucceeded
Test-NetConnection -ComputerName "management.azure.com" -Port 443 | Select-Object ComputerName, TcpTestSucceeded, PingSucceeded
'@ `
    --output json | ConvertFrom-Json | Select-Object -ExpandProperty value | Select-Object -ExpandProperty message
```

---

## Summary

| Issue | Cause | Fix |
|-------|-------|-----|
| No VM in host pool | RD Agent service stopped | Reinstall with fresh token |
| Agent service stopped | Installation failed or crashed | Generate new token and reinstall |
| Registration failure | Expired/invalid token | Update token, restart service |
| No connection | Missing session host | Wait for registration, check heartbeat |

---

**NEXT ACTION:** Run the fix script commands above and monitor for 5-10 minutes for session host to appear!

Generated: 2026-08-13  
Last Updated: After agent diagnostics identified service status = 4 (Stopped)
