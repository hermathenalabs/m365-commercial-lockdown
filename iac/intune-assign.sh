#!/bin/bash
set -euo pipefail
# Assign (or unassign) seven guide policies to the CMMC group.
#
# The policies are created by the guide (or by the other scripts in this folder) and are
# not assigned until you run this script. Assigning is a separate, reversible step.
#
# Usage:
#   intune-assign.sh [--group <GROUP_OBJECT_ID>] [--policies audit,hardening,...] [--apply]
#   intune-assign.sh [--group <GROUP_OBJECT_ID>] --remove --apply
#
# The group defaults to CMMC_GROUP_ID. Without --apply it prints what it would do and exits.
# Nothing is assigned by default.

usage() {
  cat <<'USAGE'
Assign seven guide policies to the CMMC group.

  --group <id>      Object id of the CMMC group. Default: CMMC_GROUP_ID.
  --policies <list> Comma-separated subset. Default: all.
                    Keys: audit, password, hardening, bitlocker, defender, asr, compliance
  --remove          Remove this group's assignment instead of adding it
  --apply           Actually write. Without it, this is a dry run.
  -h, --help        This text

Keys and the guide policy each one names:
  audit       Audit Policy (step 3.10)
  password    Password Policy (step 3.7)
  hardening   Windows Hardening (step 3.5)
  bitlocker   BitLocker Encryption (step 3.14)
  defender    Defender Antivirus (step 5.3)
  asr         Attack Surface Reduction (step 5.4)
  compliance  CMMC Compliance (step 6.3)

Recommended order, one step per change window:
  1. audit, password
  2. hardening
  3. defender
  4. bitlocker, verify recovery key escrow first
  5. asr
  6. compliance, before you turn on CA07 (step 6.5)
USAGE
}

GROUP="${CMMC_GROUP_ID:-}"; APPLY=0; REMOVE=0; SELECT="all"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --group)    GROUP="$2"; shift 2 ;;
    --policies) SELECT="$2"; shift 2 ;;
    --apply)    APPLY=1; shift ;;
    --remove)   REMOVE=1; shift ;;
    -h|--help)  usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done
[[ -z "${GROUP}" ]] && { echo "ERROR: set CMMC_GROUP_ID or pass --group with the object id of the CMMC group." >&2; usage; exit 2; }

: "${POLICY_AUDIT:?Set POLICY_AUDIT to the Intune object id for that policy}"
: "${POLICY_PASSWORD:?Set POLICY_PASSWORD to the Intune object id for that policy}"
: "${POLICY_HARDENING:?Set POLICY_HARDENING to the Intune object id for that policy}"
: "${POLICY_BITLOCKER:?Set POLICY_BITLOCKER to the Intune object id for that policy}"
: "${POLICY_DEFENDER:?Set POLICY_DEFENDER to the Intune object id for that policy}"
: "${POLICY_ASR:?Set POLICY_ASR to the Intune object id for that policy}"
: "${POLICY_COMPLIANCE:?Set POLICY_COMPLIANCE to the Intune object id for that policy}"

# Policy key -> Graph endpoint kind : policy id
declare -A POLICY_ID=(
  [audit]="configurationPolicies:${POLICY_AUDIT}"
  [password]="configurationPolicies:${POLICY_PASSWORD}"
  [hardening]="configurationPolicies:${POLICY_HARDENING}"
  [bitlocker]="configurationPolicies:${POLICY_BITLOCKER}"
  [defender]="configurationPolicies:${POLICY_DEFENDER}"
  [asr]="configurationPolicies:${POLICY_ASR}"
  [compliance]="deviceCompliancePolicies:${POLICY_COMPLIANCE}"
)
ORDER=(audit password hardening defender bitlocker asr compliance)

if [[ "${SELECT}" == "all" ]]; then
  TARGETS=("${ORDER[@]}")
else
  IFS=',' read -r -a TARGETS <<< "${SELECT}"
fi

TOKEN="$(az account get-access-token --resource https://graph.microsoft.com --query accessToken -o tsv)"

GROUP_NAME="$(curl -sf -H "Authorization: Bearer ${TOKEN}" \
  "https://graph.microsoft.com/v1.0/groups/${GROUP}?\$select=displayName" \
  | python3 -c 'import sys,json;print(json.load(sys.stdin).get("displayName","<unknown>"))')" \
  || { echo "ERROR: group ${GROUP} not found in the signed-in tenant." >&2; exit 1; }

MEMBERS="$(curl -sf -H "Authorization: Bearer ${TOKEN}" \
  "https://graph.microsoft.com/v1.0/groups/${GROUP}/members/\$count" -H "ConsistencyLevel: eventual" || echo "?")"

echo "target group : ${GROUP_NAME} (${GROUP}), ${MEMBERS} members"
echo "action       : $([[ ${REMOVE} -eq 1 ]] && echo REMOVE assignment || echo ADD assignment)"
echo "mode         : $([[ ${APPLY} -eq 1 ]] && echo APPLY || echo 'DRY RUN, pass --apply to write')"
echo

for key in "${TARGETS[@]}"; do
  entry="${POLICY_ID[${key}]:-}"
  [[ -z "${entry}" ]] && { echo "  ${key}: unknown policy key, skipped" >&2; continue; }
  kind="${entry%%:*}"; pid="${entry##*:}"
  api="beta"; [[ "${kind}" == "deviceCompliancePolicies" ]] && api="v1.0"

  # Read current assignments, then rewrite the full set. Graph replaces, it does not merge.
  current="$(curl -sf -H "Authorization: Bearer ${TOKEN}" \
    "https://graph.microsoft.com/${api}/deviceManagement/${kind}/${pid}/assignments" \
    | python3 -c 'import sys,json;print(json.dumps([a["target"] for a in json.load(sys.stdin).get("value",[])]))')"

  body="$(GROUP="${GROUP}" REMOVE="${REMOVE}" python3 -c '
import json, os, sys
cur = json.loads(sys.argv[1])
gid, remove = os.environ["GROUP"], os.environ["REMOVE"] == "1"
inc = {"@odata.type": "#microsoft.graph.groupAssignmentTarget", "groupId": gid}
cur = [t for t in cur if t.get("groupId") != gid or
       t.get("@odata.type") != "#microsoft.graph.groupAssignmentTarget"]
if not remove:
    cur.append(inc)
print(json.dumps({"assignments": [{"target": t} for t in cur]}))' "${current}")"

  n="$(echo "${body}" | python3 -c 'import sys,json;print(len(json.load(sys.stdin)["assignments"]))')"
  printf "  %-11s %s -> %s assignment(s)\n" "${key}" "${pid}" "${n}"

  if [[ ${APPLY} -eq 1 ]]; then
    if curl -sf -X POST -H "Authorization: Bearer ${TOKEN}" -H "Content-Type: application/json" \
         -d "${body}" \
         "https://graph.microsoft.com/${api}/deviceManagement/${kind}/${pid}/assign" >/dev/null; then
      echo "               written"
    else
      echo "               FAILED: ${key} (${pid}) was not assigned. Nothing after this ran." >&2
      exit 1
    fi
  fi
done

echo
[[ ${APPLY} -eq 0 ]] && echo "Dry run only. Re-run with --apply to write these assignments."
exit 0
