# Fix RD Agent Registration
# Simple, direct approach

Write-Host "Starting RD Agent Fix..." -ForegroundColor Green
Write-Host ""

# Step 1: Generate fresh token
Write-Host "Step 1: Generating registration token" -ForegroundColor Yellow
$expirationTime = (Get-Date).AddDays(1).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")

$hostPoolOutput = az desktopvirtualization hostpool update `
    --resource-group dwp-lab-rg `
    --name POOL-FIN-01 `
    --registration-info expiration-time=$expirationTime registration-token-operation=Update `
    -o json

if ($?) {
    $hostPoolJson = $hostPoolOutput | ConvertFrom-Json
    $registrationToken = $hostPoolJson.registrationInfo.registrationToken
    Write-Host "[OK] Token generated" -ForegroundColor Green
} else {
    Write-Host "[ERROR] Failed to generate token" -ForegroundColor Red
    Write-Host $hostPoolOutput -ForegroundColor Red
    exit 1
}

# Step 2: Create the agent installation script
Write-Host ""
Write-Host "Step 2: Preparing agent installation" -ForegroundColor Yellow

$agentInstallScript = @"
Write-Host 'Agent Installation Starting...'

`$token = '$registrationToken'

# Uninstall existing
Write-Host 'Removing old RD Agent...'
Get-Package -Name '*Remote Desktop*' -ErrorAction SilentlyContinue | Uninstall-Package -Force -ErrorAction SilentlyContinue

Start-Sleep -Seconds 3

# Create temp directory
New-Item -ItemType Directory -Path 'C:\Temp' -Force | Out-Null

# Download and install Boot Loader
Write-Host 'Installing RD Boot Loader...'
try {
    (New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4rrE', 'C:\Temp\RDBootLoader.msi')
    msiexec.exe /i 'C:\Temp\RDBootLoader.msi' /quiet /qn /norestart | Out-Null
    Write-Host 'Boot Loader installed'
} catch {
    Write-Host "Error installing Boot Loader: `$_"
}

Start-Sleep -Seconds 3

# Download and install Agent
Write-Host 'Installing RD Session Host Agent...'
try {
    (New-Object System.Net.WebClient).DownloadFile('https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RW4r5k', 'C:\Temp\RDAgent.msi')
    msiexec.exe /i 'C:\Temp\RDAgent.msi' /quiet /qn /norestart REGISTRATIONTOKEN="`$token" | Out-Null
    Write-Host 'Agent installed with registration token'
} catch {
    Write-Host "Error installing Agent: `$_"
}

Start-Sleep -Seconds 5

# Verify services
Write-Host 'Verifying services...'
`$agentService = Get-Service -Name 'RdAgent' -ErrorAction SilentlyContinue
if (`$agentService) {
    Write-Host "RdAgent status: `$(`$agentService.Status)"
    if (`$agentService.Status -ne 'Running') {
        Write-Host 'Starting RdAgent...'
        Start-Service -Name 'RdAgent' -ErrorAction SilentlyContinue
    }
} else {
    Write-Host 'RdAgent service not found'
}

Write-Host 'Agent installation script completed'
"@

# Step 3: Execute on VM
Write-Host "Step 3: Executing on session host VM" -ForegroundColor Yellow

$result = az vm run-command invoke `
    --resource-group dwp-lab-rg `
    --name AVD-HOST-01 `
    --command-id RunPowerShellScript `
    --scripts $agentInstallScript `
    -o json

$resultJson = $result | ConvertFrom-Json
Write-Host $resultJson.value[0].message -ForegroundColor Gray

if ($resultJson.value[1].message) {
    Write-Host "Errors: $($resultJson.value[1].message)" -ForegroundColor Red
}

Write-Host ""
Write-Host "Step 4: Waiting for agent registration (2-5 minutes)" -ForegroundColor Yellow

# Wait and check
$attempts = 0
$maxAttempts = 30
$found = $false

while ($attempts -lt $maxAttempts) {
    Start-Sleep -Seconds 10
    $attempts++
    Write-Host "Checking... (attempt $attempts/$maxAttempts)" -ForegroundColor Gray
    
    $token = (az account get-access-token --query accessToken -o tsv)
    $uri = "https://management.azure.com/subscriptions/a6ef000d-c479-4e39-bc3c-090bfa19f447/resourceGroups/dwp-lab-rg/providers/Microsoft.DesktopVirtualization/hostpools/POOL-FIN-01/sessionHosts?api-version=2021-07-12"
    $headers = @{"Authorization" = "Bearer $token"}
    
    try {
        $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get -ErrorAction Stop
        if ($response.value.Count -gt 0) {
            Write-Host ""
            Write-Host "[FOUND] Session host registered!" -ForegroundColor Green
            $response.value | ForEach-Object {
                Write-Host "Host: $($_.name.Split('/')[-1])" -ForegroundColor Green
                Write-Host "Status: $($_.properties.status)" -ForegroundColor Green
            }
            $found = $true
            break
        }
    } catch {
        Write-Host "Query error (this is normal): $($_.Exception.Message)" -ForegroundColor Gray
    }
}

if (-not $found) {
    Write-Host ""
    Write-Host "[WARNING] Session host not yet visible in host pool" -ForegroundColor Yellow
    Write-Host "This can take up to 5 minutes. Please wait and check again." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "[COMPLETE] RD Agent fix completed!" -ForegroundColor Green
