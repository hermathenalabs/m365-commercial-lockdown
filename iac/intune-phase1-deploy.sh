#!/bin/bash
set -euo pipefail

# Create five guide policies in Intune and assign each one to the CMMC group:
#   CMMC Compliance           guide step 6.3
#   Windows Update Ring       guide step 3.15
#   Windows Firewall          guide step 5.5
#   Defender Antivirus        guide step 5.3
#   Attack Surface Reduction  guide step 5.4
#
# Every policy goes to the CMMC group and to nothing else.
#
# PREREQUISITES:
#   1. Authenticated az session with DeviceManagementConfiguration.ReadWrite.All scope.
#      Option A: az login --tenant ${TENANT_ID}
#                (from a browser-capable machine; the signing-in account is Intune Administrator)
#      Option B: Set CLIENT_ID and CLIENT_SECRET env vars for a service principal
#                that has DeviceManagementConfiguration.ReadWrite.All app permission
#                with admin consent granted.
#   2. Run from a machine with az CLI, curl, and jq installed.
#
# USAGE:
#   export TENANT_ID=<tenant id> CMMC_GROUP_ID=<object id of the CMMC group>
#   ./intune-phase1-deploy.sh --dry-run
#   ./intune-phase1-deploy.sh
#   # or with service principal:
#   CLIENT_ID=<appId> CLIENT_SECRET=<secret> ./intune-phase1-deploy.sh

: "${TENANT_ID:?Set TENANT_ID to the Entra tenant id}"
: "${CMMC_GROUP_ID:?Set CMMC_GROUP_ID to the object id of the CMMC group}"
DRY_RUN=0
case "${1:-}" in
    "") ;;
    --dry-run) DRY_RUN=1 ;;
    *) echo "unknown argument: $1 (the only option is --dry-run)" >&2; exit 2 ;;
esac
GRAPH_ROOT="https://graph.microsoft.com"
LOG_FILE="$(dirname "$0")/intune-deployment-log.md"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# ============================================================
# Logging helper
# ============================================================
log_entry() {
    local section="${1}"
    local endpoint="${2}"
    local outcome="${3}"
    local resource_id="${4:-N/A}"
    local notes="${5:-}"
    cat >> "${LOG_FILE}" <<EOF

### ${TIMESTAMP} - ${section}
- Endpoint: ${endpoint}
- Outcome: ${outcome}
- Resource ID: ${resource_id}
- Notes: ${notes}
EOF
}

# ============================================================
# Token acquisition
# ============================================================
get_token() {
    local token
    if [[ -n "${CLIENT_ID:-}" && -n "${CLIENT_SECRET:-}" ]]; then
        echo "Using service principal credentials" >&2
        token=$(curl -s -X POST \
            "https://login.microsoftonline.com/${TENANT_ID}/oauth2/v2.0/token" \
            -d "grant_type=client_credentials" \
            -d "client_id=${CLIENT_ID}" \
            -d "client_secret=${CLIENT_SECRET}" \
            -d "scope=${GRAPH_ROOT}/.default" \
            | jq -r '.access_token')
    else
        echo "Using az CLI token" >&2
        token=$(az account get-access-token --resource "${GRAPH_ROOT}" --query accessToken -o tsv 2>/dev/null || true)
    fi

    if [[ -z "${token}" || "${token}" == "null" ]]; then
        echo "ERROR: Could not acquire a valid Graph token." >&2
        echo "Run 'az login --tenant ${TENANT_ID}' from a browser-capable machine, or set CLIENT_ID and CLIENT_SECRET." >&2
        exit 1
    fi

    echo "${token}"
}

# ============================================================
# Graph POST helper - returns resource ID
# Usage: graph_post <endpoint> <body> <description> <api version>
# ============================================================
graph_post() {
    local endpoint="${1}"
    local body="${2}"
    local description="${3}"
    local version="${4}"

    if [[ ${DRY_RUN} -eq 1 ]]; then
        echo "DRY RUN: would create ${description}" >&2
        echo "dry-run-id"
        return
    fi

    local response
    response=$(curl -s -w "\n%{http_code}" -X POST \
        "${GRAPH_ROOT}/${version}/${endpoint}" \
        -H "Authorization: Bearer ${TOKEN}" \
        -H "Content-Type: application/json" \
        -d "${body}")

    local http_code
    http_code=$(echo "${response}" | tail -n1)
    local body_response
    body_response=$(echo "${response}" | sed '$d')

    if [[ "${http_code}" == "201" || "${http_code}" == "200" ]]; then
        local resource_id
        resource_id=$(echo "${body_response}" | jq -r '.id // "unknown"')
        echo "SUCCESS: ${description} - ID: ${resource_id}" >&2
        log_entry "${description}" "POST ${version}/${endpoint}" "SUCCESS (HTTP ${http_code})" "${resource_id}"
        echo "${resource_id}"
    else
        local error_msg
        error_msg=$(echo "${body_response}" | jq -r '.error.message // "unknown error"')
        echo "FAILED: ${description} - HTTP ${http_code}: ${error_msg}" >&2
        log_entry "${description}" "POST ${version}/${endpoint}" "FAILED - HTTP ${http_code}: ${error_msg}" "N/A" "Needs operator review"
        echo ""
    fi
}

# ============================================================
# Assign one policy to the CMMC group
# Usage: graph_post_assignment <resource type> <resource id> <description> <api version>
# ============================================================
graph_post_assignment() {
    local resource_type="${1}"
    local resource_id="${2}"
    local description="${3}"
    local version="${4}"

    if [[ -z "${resource_id}" ]]; then
        echo "SKIP assignment for ${description}: no resource ID (policy creation may have failed)" >&2
        return
    fi
    if [[ ${DRY_RUN} -eq 1 ]]; then
        echo "DRY RUN: would assign ${description} to the CMMC group" >&2
        return
    fi

    local body
    body=$(cat <<EOF
{
  "assignments": [
    {
      "target": {
        "@odata.type": "#microsoft.graph.groupAssignmentTarget",
        "groupId": "${CMMC_GROUP_ID}"
      }
    }
  ]
}
EOF
)

    local response
    response=$(curl -s -w "\n%{http_code}" -X POST \
        "${GRAPH_ROOT}/${version}/deviceManagement/${resource_type}/${resource_id}/assign" \
        -H "Authorization: Bearer ${TOKEN}" \
        -H "Content-Type: application/json" \
        -d "${body}")

    local http_code
    http_code=$(echo "${response}" | tail -n1)

    if [[ "${http_code}" == "200" || "${http_code}" == "204" || "${http_code}" == "201" ]]; then
        echo "SUCCESS: Assigned ${description} to the CMMC group" >&2
        log_entry "Assignment - ${description}" \
            "POST ${version}/deviceManagement/${resource_type}/${resource_id}/assign" \
            "SUCCESS (HTTP ${http_code})" "${resource_id}" "Assigned to the CMMC group ${CMMC_GROUP_ID}"
    else
        local body_response
        body_response=$(echo "${response}" | sed '$d')
        local error_msg
        error_msg=$(echo "${body_response}" | jq -r '.error.message // "unknown error"')
        echo "FAILED: Assignment for ${description} - HTTP ${http_code}: ${error_msg}" >&2
        log_entry "Assignment - ${description}" \
            "POST ${version}/deviceManagement/${resource_type}/${resource_id}/assign" \
            "FAILED - HTTP ${http_code}: ${error_msg}" "${resource_id}" "Needs operator review"
    fi
}

# ============================================================
# Main
# ============================================================
echo "=============================="
echo " Intune deploy for the CMMC group"
echo " Timestamp: ${TIMESTAMP}"
[[ ${DRY_RUN} -eq 1 ]] && echo " DRY RUN: nothing is created"
echo "=============================="

if [[ ${DRY_RUN} -eq 0 ]]; then
    cat >> "${LOG_FILE}" <<EOF

---

## Deployment Session - ${TIMESTAMP}

**Token acquisition method:** ${CLIENT_ID:+service principal}${CLIENT_ID:-az CLI delegated}

EOF
fi

TOKEN=""
if [[ ${DRY_RUN} -eq 0 ]]; then
    TOKEN=$(get_token)
    echo "Token acquired." >&2
fi

# CMMC Compliance (guide step 6.3). The Password section stays Not configured.
COMPLIANCE_BODY='{
  "@odata.type": "#microsoft.graph.windows10CompliancePolicy",
  "displayName": "CMMC Compliance",
  "description": "Guide step 6.3. Password section left Not configured.",
  "bitLockerEnabled": true,
  "secureBootEnabled": true,
  "codeIntegrityEnabled": true,
  "storageRequireEncryption": true,
  "activeFirewallRequired": true,
  "tpmRequired": true,
  "antivirusRequired": true,
  "antiSpywareRequired": true,
  "defenderEnabled": true,
  "signatureOutOfDate": true,
  "rtpEnabled": true,
  "scheduledActionsForRule": [
    {
      "ruleName": "PasswordRequired",
      "scheduledActionConfigurations": [
        {
          "actionType": "block",
          "gracePeriodHours": 0,
          "notificationTemplateId": "",
          "notificationMessageCCList": []
        }
      ]
    }
  ]
}'
COMPLIANCE_ID=$(graph_post "deviceManagement/deviceCompliancePolicies" "${COMPLIANCE_BODY}" "CMMC Compliance" "v1.0")
graph_post_assignment "deviceCompliancePolicies" "${COMPLIANCE_ID}" "CMMC Compliance" "v1.0"

# Windows Update Ring (guide step 3.15). One ring only.
RING_BODY='{
  "@odata.type": "#microsoft.graph.windowsUpdateForBusinessConfiguration",
  "displayName": "Windows Update Ring",
  "description": "Guide step 3.15. Quality deadline 7 days, feature deadline 30 days, grace period 2 days.",
  "microsoftUpdateServiceAllowed": true,
  "driversExcluded": false,
  "qualityUpdatesDeferralPeriodInDays": 0,
  "featureUpdatesDeferralPeriodInDays": 0,
  "automaticUpdateMode": "autoInstallAtMaintenanceTime",
  "deadlineForQualityUpdatesInDays": 7,
  "deadlineForFeatureUpdatesInDays": 30,
  "deadlineGracePeriodInDays": 2
}'
RING_ID=$(graph_post "deviceManagement/deviceConfigurations" "${RING_BODY}" "Windows Update Ring" "v1.0")
graph_post_assignment "deviceConfigurations" "${RING_ID}" "Windows Update Ring" "v1.0"

# Windows Firewall (guide step 5.5)
FIREWALL_BODY='{
  "name": "Windows Firewall",
  "description": "Guide step 5.5. Firewall on for the domain, private, and public networks.",
  "platforms": "windows10",
  "technologies": "mdm",
  "roleScopeTagIds": [
    "0"
  ],
  "settings": [
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "vendor_msft_firewall_mdmstore_domainprofile_enablefirewall",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "vendor_msft_firewall_mdmstore_domainprofile_enablefirewall_true",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "vendor_msft_firewall_mdmstore_privateprofile_enablefirewall",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "vendor_msft_firewall_mdmstore_privateprofile_enablefirewall_true",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "vendor_msft_firewall_mdmstore_publicprofile_enablefirewall",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "vendor_msft_firewall_mdmstore_publicprofile_enablefirewall_true",
          "children": []
        }
      }
    }
  ]
}'
FIREWALL_ID=$(graph_post "deviceManagement/configurationPolicies" "${FIREWALL_BODY}" "Windows Firewall" "beta")
graph_post_assignment "configurationPolicies" "${FIREWALL_ID}" "Windows Firewall" "beta"

# Defender Antivirus (guide step 5.3)
DEFENDER_AV_BODY='{
  "name": "Defender Antivirus",
  "description": "Guide step 5.3.",
  "platforms": "windows10",
  "technologies": "mdm",
  "roleScopeTagIds": [
    "0"
  ],
  "settings": [
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowrealtimemonitoring",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowrealtimemonitoring_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowbehaviormonitoring",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowbehaviormonitoring_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowarchivescanning",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowarchivescanning_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowscriptscanning",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowscriptscanning_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowioavprotection",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowioavprotection_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowemailscanning",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowemailscanning_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_allowfullscanremovabledrivescanning",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_allowfullscanremovabledrivescanning_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_realtimescandirection",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_realtimescandirection_0",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_puaprotection",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_puaprotection_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_enablenetworkprotection",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_enablenetworkprotection_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_cloudblocklevel",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_cloudblocklevel_2",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_submitsamplesconsent",
        "choiceSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
          "value": "device_vendor_msft_policy_config_defender_submitsamplesconsent_1",
          "children": []
        }
      }
    },
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_signatureupdateinterval",
        "simpleSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationIntegerSettingValue",
          "value": 4
        }
      }
    }
  ]
}'
DEFENDER_AV_ID=$(graph_post "deviceManagement/configurationPolicies" "${DEFENDER_AV_BODY}" "Defender Antivirus" "beta")
graph_post_assignment "configurationPolicies" "${DEFENDER_AV_ID}" "Defender Antivirus" "beta"

# Attack Surface Reduction (guide step 5.4). Every rule is set to Block.
ASR_BODY='{
  "name": "Attack Surface Reduction",
  "description": "Guide step 5.4. All 15 rules set to Block.",
  "platforms": "windows10",
  "technologies": "mdm",
  "roleScopeTagIds": [
    "0"
  ],
  "settings": [
    {
      "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
      "settingInstance": {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance",
        "settingDefinitionId": "device_vendor_msft_policy_config_defender_attacksurfacereductionrules",
        "simpleSettingValue": {
          "@odata.type": "#microsoft.graph.deviceManagementConfigurationStringSettingValue",
          "value": "56a863a9-875e-4185-98a7-b882c64b5ce5=1|7674ba52-37eb-4a4f-a9a1-f0f9a1619a2c=1|d4f940ab-401b-4efc-aadc-ad5f3c50688a=1|9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2=1|be9ba2d9-53ea-4cdc-84e5-9b1eeee46550=1|5beb7efe-fd9a-4556-801d-275e5ffc04cc=1|d3e037e1-3eb8-44c8-a917-57927947596d=1|3b576869-a4ec-4529-8536-b80a7769e899=1|75668c1f-73b5-4cf0-bb93-3ecf5cb7cc84=1|26190899-1602-49e8-8b27-eb1d0a1ce869=1|e6db77e5-3df2-4cf1-b95a-636979351e5b=1|d1e49aac-8f56-4280-b9ba-993a6d77406c=1|b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4=1|92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b=1|c1db55ab-c21a-4637-bb3f-a12568109d35=1"
        }
      }
    }
  ]
}'
ASR_ID=$(graph_post "deviceManagement/configurationPolicies" "${ASR_BODY}" "Attack Surface Reduction" "beta")
graph_post_assignment "configurationPolicies" "${ASR_ID}" "Attack Surface Reduction" "beta"

echo ""
echo "=============================="
echo " Deploy complete."
[[ ${DRY_RUN} -eq 0 ]] && echo " Review: ${LOG_FILE}"
echo "=============================="
