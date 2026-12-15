#Requires -Version 7.0
<#
.SYNOPSIS
    Read-only check. Lists which guide policies already exist in Intune.
.DESCRIPTION
    Reads the compliance policies, device configurations, settings catalog policies, and
    Windows Hello enrollment settings in the signed-in tenant. Prints one line for each
    policy the guide creates: FOUND or MISSING. It creates, changes, and deletes nothing.
.PARAMETER TenantId
    The Entra tenant id.
.EXAMPLE
    pwsh ./intune-inventory.ps1 -TenantId <id>
#>
param(
    [Parameter(Mandatory = $true)][string]$TenantId
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module Microsoft.Graph.Authentication
Connect-MgGraph -TenantId $TenantId -Scopes "DeviceManagementConfiguration.Read.All" -NoWelcome

function Get-AllPaged {
    param([string]$Uri)
    $all = @()
    do {
        $resp = Invoke-MgGraphRequest -Method GET -Uri $Uri
        if ($resp.value) { $all += $resp.value }
        $Uri = $resp.'@odata.nextLink'
    } while ($Uri)
    return $all
}

$names = @{}
foreach ($p in (Get-AllPaged "https://graph.microsoft.com/v1.0/deviceManagement/deviceCompliancePolicies")) { $names[$p.displayName] = "compliance policy" }
foreach ($p in (Get-AllPaged "https://graph.microsoft.com/v1.0/deviceManagement/deviceConfigurations")) { $names[$p.displayName] = "device configuration" }
foreach ($p in (Get-AllPaged "https://graph.microsoft.com/beta/deviceManagement/configurationPolicies")) { $names[$p.name] = "settings catalog policy" }

# One name for each policy the guide creates, with the step that creates it.
$guide = @(
    @{ Name = "Windows Hardening";          Step = "3.5" },
    @{ Name = "Password Policy";            Step = "3.7" },
    @{ Name = "Audit Policy";               Step = "3.10" },
    @{ Name = "Time Synchronization";       Step = "3.11" },
    @{ Name = "Removable Media Control";    Step = "3.12" },
    @{ Name = "FIPS Algorithm Policy";      Step = "3.13" },
    @{ Name = "BitLocker Encryption";       Step = "3.14" },
    @{ Name = "Windows Update Ring";        Step = "3.15" },
    @{ Name = "Defender Antivirus";         Step = "5.3" },
    @{ Name = "Attack Surface Reduction";   Step = "5.4" },
    @{ Name = "Windows Firewall";           Step = "5.5" },
    @{ Name = "CMMC Compliance";            Step = "6.3" }
)

$missing = 0
foreach ($g in $guide) {
    if ($names.ContainsKey($g.Name)) {
        Write-Host ("FOUND    {0,-26} step {1}  ({2})" -f $g.Name, $g.Step, $names[$g.Name])
    } else {
        $missing++
        Write-Host ("MISSING  {0,-26} step {1}" -f $g.Name, $g.Step)
    }
}

# Windows Hello (step 6.1) is an enrollment setting, not a policy.
$hello = Get-AllPaged "https://graph.microsoft.com/v1.0/deviceManagement/deviceEnrollmentConfigurations"
$helloHit = @($hello | Where-Object { $_.'@odata.type' -like "*WindowsHelloForBusiness*" })
if ($helloHit.Count -gt 0) {
    Write-Host "FOUND    Windows Hello for Business   step 6.1  (enrollment setting)"
} else {
    $missing++
    Write-Host "MISSING  Windows Hello for Business   step 6.1"
}

Write-Host ""
Write-Host "$missing of 13 guide items are missing."
