#!/usr/bin/env python3
"""Assign the Password Policy and set three Audit Policy values from the guide.

1. Assign Password Policy (guide step 3.7) to the CMMC group.
2. Set three audit subcategories in Audit Policy (guide step 3.10) to Success+Failure:
   Audit Changes to Audit Policy, Audit Authentication Policy Change, Audit Special Logon.
   The guide lists all three as Success+Failure.

Re-reads Audit Policy live and takes its own snapshot before writing.

Set the ids first (or pass the matching flags):

  export CMMC_GROUP_ID=<object id of the CMMC group>
  export AUDIT_POLICY_ID=<object id of the Audit Policy policy>
  export POLICY_PASSWORD=<object id of the Password Policy policy>

Dry run by default. Nothing is written without --apply.
"""

from __future__ import annotations

import argparse
import copy
import json
import logging
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Optional

GRAPH = "https://graph.microsoft.com/beta"
CMMC_GROUP = os.environ.get("CMMC_GROUP_ID", "")  # object id of the CMMC group
AUDIT_POLICY = os.environ.get("AUDIT_POLICY_ID", "")  # object id of the Audit Policy policy
# object id of the password policy. The name below is only a log label.
PASSWORD_POLICY = os.environ.get("POLICY_PASSWORD", "")
PASSWORD_POLICY_NAME = "Password Policy"
SNAPSHOT_DIR = Path(".scratch/intune-cleanup")

AUDIT = "device_vendor_msft_policy_config_audit"
# Success (1) -> Success+Failure (3)
AUDIT_FLIPS = {
    f"{AUDIT}_policychange_auditpolicychange":
        f"{AUDIT}_policychange_auditpolicychange_3",
    f"{AUDIT}_policychange_auditauthenticationpolicychange":
        f"{AUDIT}_policychange_auditauthenticationpolicychange_3",
    f"{AUDIT}_accountlogonlogoff_auditspeciallogon":
        f"{AUDIT}_accountlogonlogoff_auditspeciallogon_3",
}

log = logging.getLogger("execute")


def token() -> str:
    """Return a Microsoft Graph access token from the current az login."""
    result = subprocess.run(
        ["az", "account", "get-access-token", "--resource", "https://graph.microsoft.com",
         "--query", "accessToken", "-o", "tsv"],
        capture_output=True, text=True, check=True,
    )
    return result.stdout.strip()


def graph(method: str, path: str, tok: str,
          body: Optional[dict[str, Any]] = None) -> tuple[int, str]:
    """Issue a Graph request with the body in a temp file. Returns (status, response)."""
    cmd = ["curl", "-s", "-w", "\n%{http_code}", "-X", method,
           "-H", f"Authorization: Bearer {tok}",
           "-H", "Content-Type: application/json"]
    tmp: Optional[Path] = None
    try:
        if body is not None:
            handle, name = tempfile.mkstemp(suffix=".json", prefix="graph-body-")
            tmp = Path(name)
            with open(handle, "w", encoding="utf-8") as fh:
                json.dump(body, fh)
            cmd += ["-d", f"@{tmp}"]
        cmd.append(f"{GRAPH}{path}")
        out = subprocess.run(cmd, capture_output=True, text=True, check=True).stdout
    finally:
        if tmp is not None:
            tmp.unlink(missing_ok=True)
    payload, _, code = out.rpartition("\n")
    return int(code.strip() or 0), payload


def assign(policy_id: str, label: str, tok: str, apply: bool) -> bool:
    """Assign a configuration policy to the CMMC group."""
    log.info("[1] assign %s to the CMMC group", label)
    if not apply:
        log.info("    DRY RUN, would assign to %s", CMMC_GROUP)
        return True
    body = {"assignments": [{
        "target": {"@odata.type": "#microsoft.graph.groupAssignmentTarget",
                   "groupId": CMMC_GROUP}}]}
    code, resp = graph("POST",
                       f"/deviceManagement/configurationPolicies/{policy_id}/assign", tok, body)
    if code in (200, 204):
        log.info("    assigned")
        return True
    log.error("    assign failed: HTTP %s %s", code, resp[:300])
    return False


def flip_audit(tok: str, apply: bool) -> bool:
    """Set the three audit subcategories to Success+Failure."""
    log.info("[2] set 3 audit subcategories to Success+Failure in Audit Policy")

    code, body = graph("GET", f"/deviceManagement/configurationPolicies/{AUDIT_POLICY}"
                              f"?$expand=settings", tok)
    if code != 200:
        log.error("    could not read Audit Policy: HTTP %s", code)
        return False
    policy = json.loads(body)
    log.info("    read live Audit Policy, %d settings", len(policy["settings"]))

    SNAPSHOT_DIR.mkdir(parents=True, exist_ok=True)
    snapshot = SNAPSHOT_DIR / f"{AUDIT_POLICY}.pre-auditflip.json"
    snapshot.write_text(json.dumps(policy, indent=1))
    log.info("    snapshot written to %s", snapshot)

    settings = copy.deepcopy(policy["settings"])
    changed = 0
    for entry in settings:
        inst = entry.get("settingInstance", {})
        definition = inst.get("settingDefinitionId")
        if definition in AUDIT_FLIPS:
            choice = inst.get("choiceSettingValue") or {}
            before = choice.get("value", "")
            if before != AUDIT_FLIPS[definition]:
                log.info("    %s: %s -> 3", definition.split("_")[-1],
                         before.split("_")[-1])
                choice["value"] = AUDIT_FLIPS[definition]
                changed += 1
    if changed != len(AUDIT_FLIPS):
        log.warning("    expected %d flips, made %d", len(AUDIT_FLIPS), changed)
    if changed == 0:
        log.info("    nothing to change, already correct")
        return True

    if not apply:
        log.info("    DRY RUN, would write %d settings back", len(settings))
        return True

    for entry in settings:
        entry.pop("id", None)
        entry.pop("settingDefinitions", None)
    template = policy.get("templateReference") or {}
    put: dict[str, Any] = {
        "name": policy["name"],
        "description": policy.get("description", ""),
        "platforms": policy["platforms"],
        "technologies": policy["technologies"],
        "roleScopeTagIds": policy.get("roleScopeTagIds", ["0"]),
        "settings": settings,
    }
    if template.get("templateId"):
        put["templateReference"] = {"templateId": template["templateId"]}
    if policy.get("creationSource"):
        put["creationSource"] = policy["creationSource"]

    code, resp = graph("PUT", f"/deviceManagement/configurationPolicies('{AUDIT_POLICY}')",
                       tok, put)
    if code in (200, 201, 204):
        log.info("    wrote %d settings to Audit Policy", len(settings))
        return True
    log.error("    PUT failed: HTTP %s %s", code, resp[:400])
    return False


def verify(tok: str) -> None:
    """Confirm the three values landed and the Password Policy is assigned."""
    log.info("[verify]")
    code, body = graph("GET", f"/deviceManagement/configurationPolicies/{AUDIT_POLICY}"
                              f"/settings?$top=500", tok)
    if code == 200:
        values = {}
        for entry in json.loads(body).get("value", []):
            inst = entry["settingInstance"]
            choice = inst.get("choiceSettingValue") or {}
            if choice.get("value"):
                values[inst["settingDefinitionId"]] = choice["value"]
        for definition in AUDIT_FLIPS:
            actual = values.get(definition, "MISSING").split("_")[-1]
            mark = "ok" if actual == "3" else "NOT SET"
            log.info("    %s = %s  %s", definition.split("_")[-1], actual, mark)

    code, body = graph("GET", "/deviceManagement/configurationPolicies"
                              "?$expand=assignments&$select=id,name", tok)
    if code == 200:
        for policy in json.loads(body).get("value", []):
            if policy["id"] == PASSWORD_POLICY:
                targets = policy.get("assignments", [])
                log.info("    Password Policy assignments: %d %s", len(targets),
                         "ok" if targets else "STILL UNASSIGNED")


def main() -> int:
    global CMMC_GROUP, AUDIT_POLICY, PASSWORD_POLICY
    parser = argparse.ArgumentParser(description="Execute the CMMC changes.")
    parser.add_argument("--apply", action="store_true", help="Perform the changes.")
    parser.add_argument("--cmmc-group", default=CMMC_GROUP,
                        help="Object id of the CMMC group (or set CMMC_GROUP_ID).")
    parser.add_argument("--audit-policy", default=AUDIT_POLICY,
                        help="Object id of Audit Policy (or set AUDIT_POLICY_ID).")
    parser.add_argument("--password-policy", default=PASSWORD_POLICY,
                        help="Object id of the password policy (or set POLICY_PASSWORD).")
    args = parser.parse_args()
    CMMC_GROUP, AUDIT_POLICY, PASSWORD_POLICY = (
        args.cmmc_group, args.audit_policy, args.password_policy)
    missing = [flag for flag, value in (("--cmmc-group / CMMC_GROUP_ID", CMMC_GROUP),
                                        ("--audit-policy / AUDIT_POLICY_ID", AUDIT_POLICY),
                                        ("--password-policy / POLICY_PASSWORD", PASSWORD_POLICY))
               if not value]
    if missing:
        parser.error("missing: " + ", ".join(missing))
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)-7s %(message)s",
                        datefmt="%H:%M:%S")
    tok = token()
    if not args.apply:
        log.info("DRY RUN. Nothing will be modified.")

    failed = 0
    if not assign(PASSWORD_POLICY, PASSWORD_POLICY_NAME, tok, args.apply):
        failed += 1
    if not flip_audit(tok, args.apply):
        failed += 1
    if args.apply:
        verify(tok)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
