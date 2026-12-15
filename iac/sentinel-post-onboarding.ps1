#Requires -Version 7.0
<#
.SYNOPSIS
    Set up Sentinel log storage retention and the two Sentinel alert rules from the guide.
.DESCRIPTION
    Run this after you finish guide step 5.6 (the cui-logs workspace exists, Sentinel is
    added to it, and the Microsoft Entra ID connector is on).

    It does two things:
      1. Sets log retention on the workspace to 365 days (guide step 5.6).
      2. Creates the two scheduled query rules in guide step 5.7, each set to
         create an incident, alert threshold greater than 0:
           Emergency admin account signed in   every 1 hour over the last 1 hour
           Sign-in logs stopped arriving       every 24 hours over the last 24 hours

    The guide does not give a severity for the rules. Sentinel requires one. This script
    sets High for the emergency admin rule and Medium for the logs-stopped rule.

    Uses the current Azure sign-in. It needs permission to change the workspace and to
    create Sentinel rules (Microsoft Sentinel Contributor).
.PARAMETER TenantId
    The Entra tenant id.
.PARAMETER SubscriptionId
    The Azure subscription id that holds the workspace.
.PARAMETER ResourceGroup
    The resource group that holds the workspace.
.PARAMETER WorkspaceName
    The workspace name. Defaults to cui-logs.
.PARAMETER DryRun
    Print what would change. Change nothing.
.PARAMETER Remove
    Rollback. Delete the two alert rules. Retention is left at 365 days.
.EXAMPLE
    pwsh ./sentinel-post-onboarding.ps1 -TenantId <id> -SubscriptionId <id> -ResourceGroup <name> -DryRun
    pwsh ./sentinel-post-onboarding.ps1 -TenantId <id> -SubscriptionId <id> -ResourceGroup <name>
#>
param(
    [Parameter(Mandatory = $true)][string]$TenantId,
    [Parameter(Mandatory = $true)][string]$SubscriptionId,
    [Parameter(Mandatory = $true)][string]$ResourceGroup,
    [string]$WorkspaceName = "cui-logs",
    [switch]$DryRun,
    [switch]$Remove
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$workspacePath = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.OperationalInsights/workspaces/$WorkspaceName"
$rulesPath = "$workspacePath/providers/Microsoft.SecurityInsights/alertRules"

# Guide step 5.7. Both rules: alert threshold is greater than 0, create an incident.
$rules = @(
    @{
        Id        = "emergency-admin-signed-in"
        Name      = "Emergency admin account signed in"
        Query     = 'SigninLogs | where UserPrincipalName startswith "emergency-admin"'
        Frequency = "PT1H"
        Period    = "PT1H"
        Severity  = "High"
    },
    @{
        Id        = "signin-logs-stopped-arriving"
        Name      = "Sign-in logs stopped arriving"
        Query     = 'SigninLogs | where TimeGenerated > ago(24h) | summarize Count = count() | where Count == 0'
        Frequency = "P1D"
        Period    = "P1D"
        Severity  = "Medium"
    }
)

if (-not $DryRun) {
    Import-Module Az.Accounts
    Connect-AzAccount -TenantId $TenantId -Subscription $SubscriptionId | Out-Null
}

function Invoke-Arm {
    param([string]$Method, [string]$Path, [string]$ApiVersion, [string]$Payload)
    $params = @{ Method = $Method; Path = "$Path?api-version=$ApiVersion" }
    if ($Payload) { $params.Payload = $Payload }
    $resp = Invoke-AzRestMethod @params
    if ($resp.StatusCode -ge 300) { throw "HTTP $($resp.StatusCode): $($resp.Content)" }
    return $resp
}

if ($Remove) {
    foreach ($r in $rules) {
        if ($DryRun) { Write-Host "DRY RUN: would delete rule $($r.Name)"; continue }
        Invoke-Arm -Method DELETE -Path "$rulesPath/$($r.Id)" -ApiVersion "2023-02-01" | Out-Null
        Write-Host "DELETED: $($r.Name)"
    }
    return
}

# 1. Retention, 365 days.
if ($DryRun) {
    Write-Host "DRY RUN: would set retention on $WorkspaceName to 365 days"
} else {
    $retention = @{ properties = @{ retentionInDays = 365 } } | ConvertTo-Json -Depth 4
    Invoke-Arm -Method PATCH -Path $workspacePath -ApiVersion "2022-10-01" -Payload $retention | Out-Null
    Write-Host "SET: retention on $WorkspaceName is 365 days"
}

# 2. The two rules.
foreach ($r in $rules) {
    if ($DryRun) { Write-Host "DRY RUN: would create rule $($r.Name)"; continue }
    $body = @{
        kind       = "Scheduled"
        properties = @{
            displayName         = $r.Name
            enabled             = $true
            query               = $r.Query
            queryFrequency      = $r.Frequency
            queryPeriod         = $r.Period
            severity            = $r.Severity
            triggerOperator     = "GreaterThan"
            triggerThreshold    = 0
            suppressionDuration = "PT5H"
            suppressionEnabled  = $false
            incidentConfiguration = @{
                createIncident = $true
                groupingConfiguration = @{
                    enabled              = $false
                    reopenClosedIncident = $false
                    lookbackDuration     = "PT5H"
                    matchingMethod       = "AllEntities"
                }
            }
        }
    } | ConvertTo-Json -Depth 8
    Invoke-Arm -Method PUT -Path "$rulesPath/$($r.Id)" -ApiVersion "2023-02-01" -Payload $body | Out-Null
    Write-Host "CREATED: $($r.Name)"
}
