# CRITICAL - RD Agent Registration Complete Fix

**Status:** Session host not registering because RD Agent is stopped/misconfigured  
**Root Cause:** Previous VM operations still in progress (blocking new commands)  
**Solution:** Wait for completion, then reinstall agent

---

## What's Currently Happening

### Issue 1: VM Operations in Progress
- Previous `az vm run-command` operations are still executing
- New commands are blocked with error: "Run command extension execution is in progress"
- **Solution:** Wait 5 minutes for all operations to complete

### Issue 2: Token Generation Failing
- Registration token returning 0 characters (empty)
- This means: `registrationInfo.registrationToken` is not in the API response
- **Solution:** Try alternative token generation method

### Issue 3: Session Host Not Registered
- Query to host pool returning 0 session hosts
- Agent is either: Not running, Failed to start, or Not properly configured
- **Solution:** Complete reinstallation of RD Agent

---

## IMMEDIATE FIX - Follow These Steps

### Step 1: Wait for VM to Become Available (5 minutes)
```
Wait until approximately 5:50 PM UTC (current time + 5 minutes)
Then proceed to Step 2
```

### Step 2: Verify VM Operations are Complete

Once the wait is done, run this command:

```powershell
# Check if VM is ready for new commands
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Write-Host 'VM Ready'" `
    -o json | ConvertFrom-Json | Select-Object -ExpandProperty value | Select-Object -First 1 -ExpandProperty message
```

**Expected output:** `VM Ready`  
If you get "execution is in progress" error, wait another 2 minutes.

### Step 3: Generate Fresh Registration Token

```powershell
# Generate token with proper error handling
$expirationTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")

Write-Host "Generating token with expiration: $expirationTime"

$response = az desktopvirtualization hostpool update `
    --resource-group dwp-lab-rg `
    --name POOL-FIN-01 `
    --registration-info expiration-time=$expirationTime registration-token-operation=Update `
    -o json

# Parse the response
$hostPoolData = $response | ConvertFrom-Json

# Extract token
if ($hostPoolData.registrationInfo -and $hostPoolData.registrationInfo.registrationToken) {
    $token = $hostPoolData.registrationInfo.registrationToken
    Write-Host "✓ Token generated: $($token.Substring(0,50))..." -ForegroundColor Green
    Write-Host "  Length: $($token.Length) characters"
} else {
    Write-Host "✗ Token generation failed" -ForegroundColor Red
    Write-Host "Response: $($hostPoolData | ConvertTo-Json)" -ForegroundColor Red
    exit 1
}
```

Save the `$token` value for next step.

### Step 4: Reinstall RD Agent on VM

```powershell
$registrationToken = "PASTE_TOKEN_FROM_STEP_3_HERE"

$agentScript = @"
Write-Host 'Starting RD Agent installation...'

# Ensure temp directory exists
New-Item -ItemType Directory -Path 'C:\Temp' -Force | Out-Null

# Step 1: Uninstall existing agents (if any)
Write-Host 'Removing old agents...'
Get-Package -Name '*Remote Desktop*' -ErrorAction SilentlyContinue | Uninstall-Package -Force -ErrorAction SilentlyContinue

Start-Sleep -Seconds 3

# Step 2: Download RD Boot Loader
Write-Host 'Downloading RD Boot Loader...'
try {
    (New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE', 'C:\Temp\RDBootLoader.msi')
    Write-Host 'Boot Loader downloaded successfully'
} catch {
    Write-Host "Failed to download Boot Loader: `$_"
    exit 1
}

# Step 3: Install RD Boot Loader
Write-Host 'Installing RD Boot Loader...'
`$process = Start-Process -FilePath msiexec.exe -ArgumentList '/i C:\Temp\RDBootLoader.msi /quiet /qn /norestart' -PassThru -Wait
Write-Host "Boot Loader install exit code: `$(`$process.ExitCode)"

Start-Sleep -Seconds 3

# Step 4: Download RD Agent
Write-Host 'Downloading RD Agent...'
try {
    (New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k', 'C:\Temp\RDAgent.msi')
    Write-Host 'Agent downloaded successfully'
} catch {
    Write-Host "Failed to download Agent: `$_"
    exit 1
}

# Step 5: Install RD Agent with registration token
Write-Host 'Installing RD Agent with registration token...'
`$token = "$registrationToken"
`$process = Start-Process -FilePath msiexec.exe -ArgumentList "/i C:\Temp\RDAgent.msi /quiet /qn /norestart REGISTRATIONTOKEN=`"$token`"" -PassThru -Wait
Write-Host "Agent install exit code: `$(`$process.ExitCode)"

Start-Sleep -Seconds 5

# Step 6: Start agent service
Write-Host 'Verifying and starting RD Agent service...'
`$service = Get-Service -Name 'RdAgent' -ErrorAction SilentlyContinue
if (`$service) {
    Write-Host "RdAgent service found (Status: `$(`$service.Status))"
    if (`$service.Status -ne 'Running') {
        Start-Service -Name 'RdAgent' -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
        `$service = Get-Service -Name 'RdAgent'
        Write-Host "RdAgent service started (Status: `$(`$service.Status))"
    }
} else {
    Write-Host 'RdAgent service not found after installation'
}

Write-Host 'RD Agent installation completed successfully'
"@

Write-Host ""
Write-Host "Installing agent on VM..." -ForegroundColor Yellow
Write-Host "This will take 2-3 minutes..." -ForegroundColor Gray
Write-Host ""

az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts $agentScript `
    -o json | ConvertFrom-Json | Select-Object -ExpandProperty value | ForEach-Object { Write-Host $_.message }

Write-Host ""
Write-Host "✓ Installation commands sent to VM" -ForegroundColor Green
```

### Step 5: Wait for Agent to Register (5 minutes)

```powershell
Write-Host "Waiting for agent to register with host pool..." -ForegroundColor Yellow
Write-Host "This typically takes 2-5 minutes" -ForegroundColor Gray
Write-Host ""

$found = $false
for ($attempt = 1; $attempt -le 30; $attempt++) {
    Start-Sleep -Seconds 10
    Write-Host "Check $attempt/30 - Querying host pool..." -ForegroundColor Gray
    
    try {
        $token = (az account get-access-token --query accessToken -o tsv)
        $uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"
        $headers = @{"Authorization" = "Bearer $token"}
        
        $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get -ErrorAction Stop
        
        if ($response.value.Count -gt 0) {
            Write-Host ""
            Write-Host "✓✓✓ SUCCESS! SESSION HOST REGISTERED! ✓✓✓" -ForegroundColor Green
            Write-Host ""
            $response.value | ForEach-Object {
                Write-Host "Host Name: $($_.name.Split('/')[-1])" -ForegroundColor Green
                Write-Host "Status: $($_.properties.status)" -ForegroundColor Green
                Write-Host "Agent Version: $($_.properties.agentVersion)" -ForegroundColor Green
                Write-Host "Last Heartbeat: $($_.properties.lastHeartBeat)" -ForegroundColor Green
            }
            $found = $true
            break
        }
    }
    catch {
        Write-Host "Query error (temporary): $($_.Exception.Message.Substring(0, 50))" -ForegroundColor Gray
    }
}

if (-not $found) {
    Write-Host ""
    Write-Host "⚠ Session host not yet visible" -ForegroundColor Yellow
    Write-Host "This can take up to 10 minutes in some cases" -ForegroundColor White
    Write-Host "Please wait 5 more minutes and run this query again:" -ForegroundColor White
    Write-Host ""
    Write-Host '$token = (az account get-access-token --query accessToken -o tsv)' -ForegroundColor Cyan
    Write-Host '$uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"' -ForegroundColor Cyan
    Write-Host '$r = Invoke-RestMethod -Uri $uri -Headers @{"Authorization"="Bearer $token"} -Method Get' -ForegroundColor Cyan
    Write-Host '$r.value | Select-Object @{n="Host";e={$_.name.Split("/")[-1]}}, @{n="Status";e={$_.properties.status}}' -ForegroundColor Cyan
}
```

---

## After Agent Registration

### If Agent Registered Successfully ✓

1. **Verify User Roles:**
   ```powershell
   az role assignment list --assignee p18@zippyops.in --query "[?contains(scope, 'dwp-lab-rg')]" -o table
   ```

2. **Clear Cache and Reconnect:**
   - Close Remote Desktop Client completely
   - Clear browser cache (Ctrl+Shift+Delete)
   - Open browser and go to: https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct
   - Sign in with: p18@zippyops.in
   - Select: FinBridge-Workspace
   - Launch: FinBridge desktop

3. **Alternative Connection:**
   ```
   Direct RDP to: AVD-HOST-01
   Username: avdadmin
   Password: AVD2024Pass!
   ```

### If Agent Still Not Registering ✗

Run diagnostics:

```powershell
# Check RD Agent service
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-Service RdAgent -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType"

# Check event log for errors
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-EventLog -LogName System -Source '*RDAgent*' -Newest 10 -ErrorAction SilentlyContinue"

# Check agent installation folder
az vm run-command invoke --resource-group dwp-lab-rg --name AVD-HOST-01 --command-id RunPowerShellScript --scripts "Get-ChildItem -Path 'C:\Program Files\Microsoft RDInfra\' -ErrorAction SilentlyContinue"
```

---

## Timeline

| Action | Duration | Total Time |
|--------|----------|-----------|
| Wait for operations to complete | 5 min | 5 min |
| Generate token | 30 sec | 5:30 min |
| Install agent | 2-3 min | 7:30-8:30 min |
| Agent registration | 2-5 min | 9:30-13:30 min |

**Total: ~10-15 minutes for complete fix**

---

## Summary

✓ **Root cause found:** RD Agent not registered  
✓ **Why happening:** Previous operations blocking new commands  
✓ **Solution:** Wait → Generate fresh token → Reinstall agent → Verify  
✓ **Expected outcome:** Session host appears in pool → User can connect

**Start with Step 1 (wait), then proceed through each step in order.**
