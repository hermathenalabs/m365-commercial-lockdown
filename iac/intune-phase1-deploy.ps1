#Requires -Version 7.0
<#
.SYNOPSIS
    Create five guide policies in Intune and assign each one to the CMMC group.
.DESCRIPTION
    Creates these policies, in this order:
      CMMC Compliance           guide step 6.3
      Windows Update Ring       guide step 3.15
      Windows Firewall          guide step 5.5
      Defender Antivirus        guide step 5.3
      Attack Surface Reduction  guide step 5.4

    Every policy goes to the CMMC group and to nothing else. A policy that already exists
    by name is not created again. It is only assigned.
.PARAMETER TenantId
    The Entra tenant id.
.PARAMETER CmmcGroupId
    The object id of the CMMC group.
.PARAMETER DryRun
    Print what would be created. Change nothing.
.PARAMETER Remove
    Rollback. Delete the five policies this script creates, found by name.
.EXAMPLE
    pwsh ./intune-phase1-deploy.ps1 -TenantId <id> -CmmcGroupId <id> -DryRun
    pwsh ./intune-phase1-deploy.ps1 -TenantId <id> -CmmcGroupId <id>
    pwsh ./intune-phase1-deploy.ps1 -TenantId <id> -CmmcGroupId <id> -Remove
#>
param(
    [Parameter(Mandatory = $true)][string]$TenantId,
    [Parameter(Mandatory = $true)][string]$CmmcGroupId,
    [switch]$DryRun,
    [switch]$Remove
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$LOG_FILE = Join-Path $PSScriptRoot "intune-deployment-log.md"

function Write-Log {
    param([string]$Message)
    $line = "[$(Get-Date -Format 'yyyy-MM-ddTHH:mm:ssZ')] $Message"
    Write-Host $line
    if (-not $DryRun) { Add-Content -Path $LOG_FILE -Value $line }
}

# Each policy: where it lives, which API version, and its body.
$compliance = @'
@@COMPLIANCE@@
'@

$ring = @'
@@RING@@
'@

$firewall = @'
@@FIREWALL@@
'@

$antivirus = @'
@@ANTIVIRUS@@
'@

$asr = @'
@@ASR@@
'@

$policies = @(
    @{ Name = "CMMC Compliance";          Path = "v1.0/deviceManagement/deviceCompliancePolicies"; Body = $compliance },
    @{ Name = "Windows Update Ring";      Path = "v1.0/deviceManagement/deviceConfigurations";     Body = $ring },
    @{ Name = "Windows Firewall";         Path = "beta/deviceManagement/configurationPolicies";    Body = $firewall },
    @{ Name = "Defender Antivirus";       Path = "beta/deviceManagement/configurationPolicies";    Body = $antivirus },
    @{ Name = "Attack Surface Reduction"; Path = "beta/deviceManagement/configurationPolicies";    Body = $asr }
)

function Find-Policy {
    param([string]$Path, [string]$Name)
    $field = if ($Path -like "*configurationPolicies") { "name" } else { "displayName" }
    $filter = [uri]::EscapeDataString("$field eq '$Name'")
    $resp = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/$Path?`$filter=$filter"
    $hit = @($resp.value)
    if ($hit.Count -gt 0) { return $hit[0].id }
    return $null
}

if (-not $DryRun) {
    Import-Module Microsoft.Graph.Authentication
    Connect-MgGraph -TenantId $TenantId -Scopes "DeviceManagementConfiguration.ReadWrite.All" -NoWelcome
}

Write-Log "Intune deploy for the CMMC group. Tenant $TenantId."
if ($DryRun) { Write-Log "DRY RUN: nothing is created." }

if ($Remove) {
    foreach ($p in $policies) {
        $id = if ($DryRun) { $null } else { Find-Policy -Path $p.Path -Name $p.Name }
        if ($DryRun) { Write-Log "DRY RUN: would delete $($p.Name)"; continue }
        if (-not $id) { Write-Log "NOT FOUND: $($p.Name)"; continue }
        Invoke-MgGraphRequest -Method DELETE -Uri "https://graph.microsoft.com/$($p.Path)/$id" | Out-Null
        Write-Log "DELETED: $($p.Name) ($id)"
    }
    return
}

$assignBody = @{
    assignments = @(
        @{ target = @{ "@odata.type" = "#microsoft.graph.groupAssignmentTarget"; groupId = $CmmcGroupId } }
    )
} | ConvertTo-Json -Depth 6

$failed = 0
foreach ($p in $policies) {
    if ($DryRun) {
        Write-Log "DRY RUN: would create $($p.Name) and assign it to the CMMC group"
        continue
    }
    try {
        $id = Find-Policy -Path $p.Path -Name $p.Name
        if ($id) {
            Write-Log "EXISTS: $($p.Name) ($id), creating nothing"
        } else {
            $created = Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/$($p.Path)" -Body $p.Body -ContentType "application/json"
            $id = $created.id
            Write-Log "CREATED: $($p.Name) ($id)"
        }
        Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/$($p.Path)/$id/assign" -Body $assignBody -ContentType "application/json" | Out-Null
        Write-Log "ASSIGNED: $($p.Name) to the CMMC group"
    } catch {
        $failed++
        Write-Log "FAILED: $($p.Name). $($_.Exception.Message)"
    }
}

Write-Log "Done. Failures: $failed."
if ($failed -gt 0) { exit 1 }
