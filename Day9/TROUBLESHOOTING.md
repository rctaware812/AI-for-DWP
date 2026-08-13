# AVD Deployment Troubleshooting Guide

## Common Issues and Solutions

### Issue 1: Session Host Not Appearing in Host Pool

**Symptoms:**
- Session host doesn't show in host pool after 5+ minutes
- Status shows "None" or "Unknown"

**Root Causes:**
1. Registration token expired
2. RD Agent installation failed
3. Network connectivity issue
4. Agent services not running

**Solutions:**

```powershell
# Check 1: Verify registration token is valid
$hostPool = az desktopvirtualization hostpool show `
    --resource-group dwp-lab-rg `
    --name POOL-FIN-01 --output json | ConvertFrom-Json
    
Write-Host "Token expiration: $($hostPool.registrationInfo.expirationTime)"
Write-Host "Current time: $(Get-Date -Format 'u')"

# Check 2: View RD Agent installation logs on VM
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-EventLog -LogName Application -Source 'Remote Desktop Agent' -Newest 20 | Format-List"

# Check 3: Verify RD services are running
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-Service -Name 'Remote Desktop Agent*', 'RDAgentBootLoader' | Select-Object Name, Status, StartType"

# Check 4: Generate new registration token and re-register
$expireTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("o")
$hostPool = az desktopvirtualization hostpool update `
    --resource-group dwp-lab-rg `
    --name POOL-FIN-01 `
    --registration-info registration-token-operation=Update expiration-time=$expireTime `
    --output json | ConvertFrom-Json

Write-Host "New token generated, valid until: $($hostPool.registrationInfo.expirationTime)"
Write-Host "Re-run agent installation with new token on the VM"
```

---

### Issue 2: User Cannot Connect (Access Denied)

**Symptoms:**
- User sees "Access Denied" error
- User appears in console but can't connect
- Role assignments don't show in portal

**Root Causes:**
1. Role assignment not yet propagated (network latency)
2. Wrong scope for role assignment
3. User account not found in tenant
4. Incorrect role assigned

**Solutions:**

```powershell
# Check 1: Verify user exists in Azure AD
az ad user show --id "p18@zippyops.in" --query "[id, displayName, userPrincipalName]"

# Check 2: List all role assignments for user
$userId = az ad user show --id "p18@zippyops.in" --query id -o tsv
az role assignment list --assignee $userId --output table

# Check 3: Verify specific role assignments
# Should have TWO roles:
# 1. Desktop Virtualization User (on application group)
# 2. Virtual Machine User Login (on VM)

$roles = az role assignment list --assignee $userId --output json | ConvertFrom-Json
$roles | Where-Object { $_.roleDefinitionName -match "Desktop|Virtual" } | Select-Object roleDefinitionName, scope

# Check 4: Wait for propagation (15 minutes)
Write-Host "Waiting for role propagation (this can take up to 15 minutes)..."
Start-Sleep -Seconds 900

# Check 5: If still not working, remove and re-assign roles
$appGroupScope = "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourcegroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/applicationgroups/FinBridge-DAG"
$vmScope = "/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.Compute/virtualMachines/AVD-HOST-01"

# Remove old assignments
az role assignment delete --assignee $userId --role "Desktop Virtualization User" --scope $appGroupScope
az role assignment delete --assignee $userId --role "Virtual Machine User Login" --scope $vmScope

# Wait and re-assign
Start-Sleep -Seconds 30

az role assignment create --assignee $userId --role "Desktop Virtualization User" --scope $appGroupScope
az role assignment create --assignee $userId --role "Virtual Machine User Login" --scope $vmScope

Write-Host "Roles re-assigned. Wait 15 minutes for propagation."
```

---

### Issue 3: VM Creation Failed

**Symptoms:**
- VM create command exits with error
- VM shows in "Creating" state indefinitely
- Cannot connect to VM after creation

**Root Causes:**
1. Insufficient quota in region
2. Image not available in region
3. VM size not available
4. Network/NSG configuration error

**Solutions:**

```powershell
# Check 1: Verify VM size availability in region
az vm list-skus --location centralus --query "[?name=='Standard_B2ms']" --all

# Check 2: Verify image availability
az vm image list --publisher MicrosoftWindowsDesktop --offer windows-11 --all

# Check 3: Check current quota usage
az vm list --resource-group dwp-lab-rg --query "[].hardwareProfile.vmSize" -o table

# Check 4: Delete failed VM and retry
az vm delete --resource-group dwp-lab-rg --name AVD-HOST-01 --yes

# Check 5: Retry with different size if B2ms unavailable
# Alternative: Standard_B2s (2 vCPU, 2GB RAM - less resources)
# or Standard_D2s_v3 (2 vCPU, 8GB RAM - more resources)

# Re-run deployment script after fixing issue
```

---

### Issue 4: Agent Installation Timeout

**Symptoms:**
- Agent installation takes too long
- "Long-running operation wait cancelled"
- Registry timeout errors

**Root Causes:**
1. VM disk I/O bottleneck
2. Windows Update running
3. Windows Defender scanning
4. Network connectivity issue

**Solutions:**

```powershell
# Check 1: Monitor VM resource utilization
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 10 Name, @{Name='CPU%';Expression={[math]::Round($_.CPU*100,2)}}"

# Check 2: Check Windows Update status
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-Service -Name 'wuauserv' | Select-Object Name, Status, StartType"

# Check 3: Check disk space
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-PSDrive C | Select-Object Name, @{Name='Used%';Expression={[math]::Round(($_.Used/($_.Used+$_.Free))*100,2)}}"

# Check 4: Review MSI installation log
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-ChildItem 'C:\Windows\Temp\RDAgent*.log' | ForEach-Object { Get-Content $_ | Select-Object -Last 50 }"

# Check 5: Restart and retry if stuck
az vm restart --resource-group dwp-lab-rg --name AVD-HOST-01

# Wait 5 minutes then run configure script again
.\05-configure-session-host.ps1 -ResourceGroup dwp-lab-rg -VMName AVD-HOST-01 -HostPoolName POOL-FIN-01
```

---

### Issue 5: RDP Connection Refused

**Symptoms:**
- "Cannot connect to remote computer"
- "Connection timeout"
- Port 3389 not responding

**Root Causes:**
1. NSG blocking RDP port
2. VM not powered on
3. RDP service not running
4. Firewall on VM blocking RDP

**Solutions:**

```powershell
# Check 1: Verify VM is powered on
$vm = az vm show --resource-group dwp-lab-rg --name AVD-HOST-01 -d --output json | ConvertFrom-Json
Write-Host "Power State: $($vm.powerState)"
Write-Host "Public IP: $($vm.publicIps)"

# Check 2: Power on VM if off
if ($vm.powerState -eq "VM deallocated") {
    az vm start --resource-group dwp-lab-rg --name AVD-HOST-01
    Write-Host "VM starting... wait 2 minutes"
    Start-Sleep -Seconds 120
}

# Check 3: Check RDP listener
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-NetTCPConnection -LocalPort 3389 -ErrorAction SilentlyContinue | Select-Object LocalAddress, LocalPort, State"

# Check 4: Verify RDP service running
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Get-Service -Name 'TermService' | Select-Object Name, Status, StartType"

# Check 5: Start RDP service if stopped
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts "Start-Service -Name TermService; Set-Service -Name TermService -StartupType Automatic"

# Check 6: Verify NSG allows RDP
az network nsg rule list --resource-group dwp-lab-rg --nsg-name AVD-HOST-01NSG --query "[?destinationPortRange=='3389']"
```

---

### Issue 6: Workspace Not Visible to User

**Symptoms:**
- User doesn't see workspace in RD Client
- Workspace appears empty
- Application group not loading

**Root Causes:**
1. Application group not published
2. Workspace not registered with app group
3. User not assigned to app group
4. Feed refresh needed

**Solutions:**

```powershell
# Check 1: Verify workspace registration
$workspace = az desktopvirtualization workspace show `
    --resource-group dwp-lab-rg `
    --name FinBridge-Workspace `
    --output json | ConvertFrom-Json

Write-Host "Workspace: $($workspace.name)"
Write-Host "App Groups: $($workspace.applicationGroupReferences.Count)"
$workspace.applicationGroupReferences | ForEach-Object { Write-Host "  - $_" }

# Check 2: Verify app group is linked to host pool
$appGroup = az desktopvirtualization applicationgroup show `
    --resource-group dwp-lab-rg `
    --name FinBridge-DAG `
    --output json | ConvertFrom-Json

Write-Host "App Group: $($appGroup.name)"
Write-Host "Type: $($appGroup.applicationGroupType)"
Write-Host "Host Pool: $($appGroup.hostPoolArmPath)"

# Check 3: Verify user has access to app group
az role assignment list `
    --assignee "p18@zippyops.in" `
    --query "[?contains(scope, 'applicationgroups')]" `
    --output table

# Check 4: Try clearing RD Client cache and re-adding workspace
# In RD Client:
# 1. Remove workspace
# 2. Wait 30 seconds
# 3. Re-add workspace
# 4. Sign out and sign back in

# Check 5: Verify web access URL
$uri = "https://rdweb.wvd.microsoft.com/arm/webfeeds/windows/direct"
Write-Host "Web feed URL: $uri"
Write-Host "Test access with browser (must sign in as $UserEmail)"
```

---

### Issue 7: High CPU/Memory Usage

**Symptoms:**
- Session host running slow
- High CPU or memory usage
- Performance degradation

**Root Causes:**
1. Too many users connected
2. Antivirus/Windows Defender scanning
3. Background services consuming resources
4. Memory leak in application

**Solutions:**

```powershell
# Check 1: Current session count
$token = az account get-access-token --query accessToken -o tsv
$uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"

$headers = @{ "Authorization" = "Bearer $token"; "Content-Type" = "application/json" }
$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
$response.value | ForEach-Object { 
    Write-Host "Host: $($_.name)"
    Write-Host "  Active Sessions: $($_.properties.sessions)"
}

# Check 2: Top processes by CPU/Memory
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts @"
Write-Output 'Top CPU processes:'
Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name, CPU, Memory

Write-Output 'Top Memory processes:'
Get-Process | Sort-Object Memory -Descending | Select-Object -First 5 Name, @{N='Memory(MB)';E={[math]::Round($_.Memory/1MB,2)}}
"@

# Check 3: Disable non-essential Windows services
az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts @"
# Disable unnecessary services for better performance
@(
    'DiagTrack',           # Diagnostic Tracking
    'dmwappushservice',    # DiagTrack helper
    'SysMain',             # Superfetch
    'WSearch',             # Windows Search
    'WMPNetworkSvc'        # Windows Media Player
) | ForEach-Object {
    Get-Service -Name `$_ -ErrorAction SilentlyContinue | Set-Service -StartupType Disabled
    Write-Output "Disabled: `$_"
}
"@

# Check 4: Increase max session limit if needed
# (Currently set to 5 - can increase to 10-15 depending on load)
```

---

## 🔍 General Diagnostics

```powershell
# Comprehensive health check
Write-Host "=== AVD Environment Health Check ===" -ForegroundColor Green

# 1. Resource Group
$rg = az group show --name dwp-lab-rg --output json | ConvertFrom-Json
Write-Host "Resource Group: $($rg.name) ✓"

# 2. Host Pool
$hp = az desktopvirtualization hostpool show --resource-group dwp-lab-rg --name POOL-FIN-01 --output json | ConvertFrom-Json
Write-Host "Host Pool: $($hp.name) ($($hp.hostPoolType)) ✓"

# 3. VM Status
$vm = az vm show --resource-group dwp-lab-rg --name AVD-HOST-01 --output json | ConvertFrom-Json
Write-Host "VM: $($vm.name) - $($vm.provisioningState) ✓"

# 4. User Access
az role assignment list --assignee "p18@zippyops.in" --output json | ConvertFrom-Json | ForEach-Object {
    Write-Host "Role: $($_.roleDefinitionName) ✓"
}

Write-Host "=== All systems operational ===" -ForegroundColor Green
```

---

## 📞 Escalation

If issues persist after troubleshooting:

1. **Collect diagnostics:**
   ```powershell
   # Gather all relevant info
   az resource list --resource-group dwp-lab-rg --output json > rg-resources.json
   az role assignment list --assignee "p18@zippyops.in" --output json > user-roles.json
   ```

2. **Contact Azure Support** with:
   - Diagnostic files
   - Exact error messages
   - Steps to reproduce
   - Screenshot of issue

3. **Reference Azure Virtual Desktop Docs:**
   - https://learn.microsoft.com/en-us/azure/virtual-desktop/troubleshoot-agent

---

**Last Updated:** 2026-08-13
