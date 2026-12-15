#Requires -Version 7.0
<#
.SYNOPSIS
    Create the Logon Banner policy (guide step 3.6) and assign it to the CMMC group.
.DESCRIPTION
    Sets the two Interactive Logon settings with the exact words from guide step 3.6.
    The only value you supply is your company's legal name, which replaces [Company].
    The policy goes to the CMMC group and to nothing else.
.PARAMETER TenantId
    The Entra tenant id.
.PARAMETER CmmcGroupId
    The object id of the CMMC group.
.PARAMETER CompanyName
    Your company's legal name, as it should appear in the banner.
.PARAMETER DryRun
    Print the policy. Change nothing.
.PARAMETER Remove
    Rollback. Delete the Logon Banner policy, found by name.
.EXAMPLE
    pwsh ./intune-logon-banner.ps1 -TenantId <id> -CmmcGroupId <id> -CompanyName "Example LLC" -DryRun
    pwsh ./intune-logon-banner.ps1 -TenantId <id> -CmmcGroupId <id> -CompanyName "Example LLC"
    pwsh ./intune-logon-banner.ps1 -TenantId <id> -CmmcGroupId <id> -CompanyName "Example LLC" -Remove
#>
param(
    [Parameter(Mandatory = $true)][string]$TenantId,
    [Parameter(Mandatory = $true)][string]$CmmcGroupId,
    [Parameter(Mandatory = $true)][string]$CompanyName,
    [switch]$DryRun,
    [switch]$Remove
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$PolicyName = "Logon Banner"
$Uri = "https://graph.microsoft.com/beta/deviceManagement/configurationPolicies"
$Prefix = "device_vendor_msft_policy_config_localpoliciessecurityoptions_interactivelogon_"

# Words from guide step 3.6. [Company] is replaced with the company name.
$Title = "WARNING: AUTHORIZED USE ONLY"
$Text  = "This is a $CompanyName information system. It is used to reach Controlled Unclassified Information. Use of this system may be monitored, recorded, and audited. Unauthorized use is prohibited and subject to criminal and civil penalties. Use of this system means you consent to monitoring and recording."

function New-StringSetting {
    param([string]$DefinitionId, [string]$Value)
    @{
        "@odata.type"   = "#microsoft.graph.deviceManagementConfigurationSetting"
        settingInstance = @{
            "@odata.type"       = "#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance"
            settingDefinitionId = $DefinitionId
            simpleSettingValue  = @{
                "@odata.type" = "#microsoft.graph.deviceManagementConfigurationStringSettingValue"
                value         = $Value
            }
        }
    }
}

$body = @{
    name         = $PolicyName
    description  = "Guide step 3.6."
    platforms    = "windows10"
    technologies = "mdm"
    roleScopeTagIds = @("0")
    settings     = @(
        (New-StringSetting -DefinitionId ($Prefix + "messagetitleforusersattemptingtologon") -Value $Title),
        (New-StringSetting -DefinitionId ($Prefix + "messagetextforusersattemptingtologon") -Value $Text)
    )
} | ConvertTo-Json -Depth 10

if ($DryRun) {
    Write-Host "DRY RUN: would create $PolicyName and assign it to the CMMC group."
    Write-Host $body
    return
}

Import-Module Microsoft.Graph.Authentication
Connect-MgGraph -TenantId $TenantId -Scopes "DeviceManagementConfiguration.ReadWrite.All" -NoWelcome

$filter = [uri]::EscapeDataString("name eq '$PolicyName'")
$found = @((Invoke-MgGraphRequest -Method GET -Uri ($Uri + "?" + [char]36 + "filter=" + $filter)).value)

if ($Remove) {
    if ($found.Count -eq 0) { Write-Host "NOT FOUND: $PolicyName"; return }
    Invoke-MgGraphRequest -Method DELETE -Uri "$Uri/$($found[0].id)" | Out-Null
    Write-Host "DELETED: $PolicyName ($($found[0].id))"
    return
}

if ($found.Count -gt 0) {
    $id = $found[0].id
    Write-Host "EXISTS: $PolicyName ($id), creating nothing"
} else {
    $id = (Invoke-MgGraphRequest -Method POST -Uri $Uri -Body $body -ContentType "application/json").id
    Write-Host "CREATED: $PolicyName ($id)"
}

$assign = @{
    assignments = @(
        @{ target = @{ "@odata.type" = "#microsoft.graph.groupAssignmentTarget"; groupId = $CmmcGroupId } }
    )
} | ConvertTo-Json -Depth 6
Invoke-MgGraphRequest -Method POST -Uri "$Uri/$id/assign" -Body $assign -ContentType "application/json" | Out-Null
Write-Host "ASSIGNED: $PolicyName to the CMMC group"
