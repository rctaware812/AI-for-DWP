# Diagnostic script to identify session host registration issues

# Get VM instance view with all details
$vm = az vm show --resource-group dwp-lab-rg --name AVD-HOST-01 --output json | ConvertFrom-Json
Write-Host "VM Name: $($vm.name)"
Write-Host "VM Type: $($vm.type)"
Write-Host "Location: $($vm.location)"
Write-Host ""

# Get detailed status
$vmInstanceView = az vm get-instance-view --resource-group dwp-lab-rg --name AVD-HOST-01 --output json | ConvertFrom-Json
Write-Host "Provisioning State: $($vmInstanceView.provisioningState)"

$powerStatus = $vmInstanceView.statuses | Where-Object { $_.code -like "PowerState/*" }
Write-Host "Power State: $($powerStatus.displayStatus)"
Write-Host ""

# Check if RD Agent can be reached
Write-Host "Attempting to run command on VM..." -ForegroundColor Yellow
try {
    $cmdResult = az vm run-command invoke `
        --resource-group dwp-lab-rg `
        --name AVD-HOST-01 `
        --command-id RunPowerShellScript `
        --scripts "Write-Host 'VM is accessible'; Get-Service RdAgent -ErrorAction SilentlyContinue | Select-Object Name, Status" `
        --output json | ConvertFrom-Json
    
    Write-Host "Command Output:" -ForegroundColor Green
    Write-Host $cmdResult.value[0].message -ForegroundColor Green
    Write-Host $cmdResult.value[0].message | Select-String -Pattern "RdAgent" -ErrorAction SilentlyContinue
}
catch {
    Write-Host "Error running command: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "Checking for RD Boot Loader Service..." -ForegroundColor Yellow
try {
    $bootLoaderResult = az vm run-command invoke `
        --resource-group dwp-lab-rg `
        --name AVD-HOST-01 `
        --command-id RunPowerShellScript `
        --scripts "Get-Service -Name '*Boot*' -ErrorAction SilentlyContinue | Select-Object Name, Status" `
        --output json | ConvertFrom-Json
    
    Write-Host $bootLoaderResult.value[0].message -ForegroundColor Green
}
catch {
    Write-Host "Error: $_" -ForegroundColor Red
}
