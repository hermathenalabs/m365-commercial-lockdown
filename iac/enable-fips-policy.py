#!/usr/bin/env python3
"""Create the FIPS Algorithm Policy (guide step 3.13) in Intune and assign it to the CMMC group.

The policy sets one value: Allow Fips Algorithm Policy = Allow. A single-setting policy
cannot take any neighbouring setting with it when the settings catalog editor is used.

Auth: uses the current az login. The caller chooses the tenant by signing in first.

Set the CMMC group first (or pass --cmmc-group):
  export CMMC_GROUP_ID=<object id of the CMMC group>

Usage:
  enable-fips-policy.py --dry-run          # print the payload, change nothing
  enable-fips-policy.py --create           # create and assign
  enable-fips-policy.py --verify           # read it back
"""

from __future__ import annotations

import argparse
import json
import logging
import os
import subprocess
import sys
import urllib.error
import urllib.request
from typing import Any, Dict

GRAPH = "https://graph.microsoft.com/beta"
CMMC_GROUP_ID = os.environ.get("CMMC_GROUP_ID", "")   # "CMMC"
POLICY_NAME = "FIPS Algorithm Policy"
SETTING = "device_vendor_msft_policy_config_cryptography_allowfipsalgorithmpolicy"

log = logging.getLogger("fips")


def token() -> str:
    """Graph token from the active az session."""
    proc = subprocess.run(
        ["az", "account", "get-access-token", "--resource", "https://graph.microsoft.com",
         "--query", "accessToken", "-o", "tsv"],
        capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise SystemExit("No Graph token from the current az login.")
    return proc.stdout.strip()


def call(tok: str, method: str, url: str, body: Dict[str, Any] | None = None) -> Any:
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, method=method, data=data)
    req.add_header("Authorization", f"Bearer {tok}")
    if data:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req) as resp:
            raw = resp.read()
            return json.loads(raw) if raw else None
    except urllib.error.HTTPError as exc:
        raise SystemExit(f"Graph {method} {url} failed ({exc.code}): "
                         f"{exc.read().decode(errors='replace')[:500]}") from exc


def payload() -> Dict[str, Any]:
    """The policy object. Choice setting, Allow, which is optionValue 1."""
    return {
        "name": POLICY_NAME,
        "description": "Enables the Windows FIPS algorithm policy.",
        "platforms": "windows10",
        "technologies": "mdm",
        "roleScopeTagIds": ["0"],
        "settings": [{
            "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
            "settingInstance": {
                "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
                "settingDefinitionId": SETTING,
                "choiceSettingValue": {
                    "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
                    "value": f"{SETTING}_1",
                    "children": [],
                },
            },
        }],
    }


def create(tok: str) -> str:
    existing = call(tok, "GET",
                    f"{GRAPH}/deviceManagement/configurationPolicies?$select=id,name")
    for p in existing.get("value", []):
        if p["name"] == POLICY_NAME:
            raise SystemExit(f"A policy named {POLICY_NAME!r} already exists ({p['id']}). "
                             "Nothing created.")

    created = call(tok, "POST", f"{GRAPH}/deviceManagement/configurationPolicies", payload())
    pid = created["id"]
    log.info("created policy %s", pid)

    call(tok, "POST",
         f"{GRAPH}/deviceManagement/configurationPolicies('{pid}')/assign",
         {"assignments": [{
             "target": {
                 "@odata.type": "#microsoft.graph.groupAssignmentTarget",
                 "groupId": CMMC_GROUP_ID,
             },
         }]})
    log.info("assigned to the CMMC group")
    return pid


def verify(tok: str) -> int:
    pols = call(tok, "GET",
                f"{GRAPH}/deviceManagement/configurationPolicies?$select=id,name")
    match = [p for p in pols.get("value", []) if p["name"] == POLICY_NAME]
    if not match:
        log.error("policy not found")
        return 1
    pid = match[0]["id"]
    settings = call(tok, "GET",
                    f"{GRAPH}/deviceManagement/configurationPolicies('{pid}')/settings")
    vals = [s["settingInstance"]["choiceSettingValue"]["value"]
            for s in settings.get("value", [])]
    assigns = call(tok, "GET",
                   f"{GRAPH}/deviceManagement/configurationPolicies('{pid}')/assignments")
    groups = [a["target"].get("groupId") for a in assigns.get("value", [])]

    log.info("policy   : %s", pid)
    log.info("settings : %s", vals)
    log.info("assigned : %s", groups)
    ok = vals == [f"{SETTING}_1"] and CMMC_GROUP_ID in groups
    log.info("RESULT   : %s", "correct" if ok else "NOT as expected")
    return 0 if ok else 1


def main() -> int:
    global CMMC_GROUP_ID
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--dry-run", action="store_true", help="print the payload, change nothing")
    g.add_argument("--create", action="store_true", help="create and assign the policy")
    g.add_argument("--verify", action="store_true", help="read the policy back")
    ap.add_argument("--cmmc-group", default=CMMC_GROUP_ID,
                    help="Object id of the CMMC group (or set CMMC_GROUP_ID).")
    args = ap.parse_args()
    CMMC_GROUP_ID = args.cmmc_group
    if (args.create or args.dry_run or args.verify) and not CMMC_GROUP_ID:
        ap.error("--cmmc-group or CMMC_GROUP_ID is required")

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")

    if args.dry_run:
        print(json.dumps(payload(), indent=1))
        print(f"\nwould assign to group {CMMC_GROUP_ID} (CMMC)")
        return 0

    tok = token()
    if args.create:
        pid = create(tok)
        log.info("done. Now run --verify. Policy id %s", pid)
        return 0
    return verify(tok)


if __name__ == "__main__":
    sys.exit(main())
