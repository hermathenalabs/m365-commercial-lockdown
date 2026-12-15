#!/usr/bin/env python3
"""Create the Time Synchronization and Removable Media Control policies from the guide.

Both policies are assigned to the CMMC group, and only to the CMMC group.

Policies created:

  Time Synchronization       guide step 3.11, NTP client enabled, server time.nist.gov
  Removable Media Control    guide step 3.12, deny write to removable classes, deny execute from USB

Every choice option is checked against the live catalog before anything is created.

Set the CMMC group first (or pass --cmmc-group):

  export CMMC_GROUP_ID=<object id of the CMMC group>

Run with no flags for a dry run. Nothing is created without --apply.
"""

from __future__ import annotations

import argparse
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

W32 = "device_vendor_msft_policy_config_admx_w32time_w32time_policy"
NTPC = f"{W32}_configure_ntpclient"
RS = "device_vendor_msft_policy_config_admx_removablestorage"
RS_USER = "user_vendor_msft_policy_config_admx_removablestorage"

# Time source from guide step 3.11. 0x9 = client mode, special poll interval.
NTP_SOURCE = "time.nist.gov,0x9"

log = logging.getLogger("build")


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


def validate_options(tok: str, wanted: dict[str, str]) -> bool:
    """Confirm every choice option id actually exists before creating anything.

    A wrong option id produces a policy that saves but carries a setting the device
    silently ignores, which is the exact failure this tenant has been bitten by. Fail
    loudly here instead.
    """
    ok = True
    for definition, option in wanted.items():
        code, body = graph(
            "GET", f"/deviceManagement/configurationSettings?$filter=id%20eq%20'{definition}'", tok)
        if code != 200:
            log.error("  cannot read definition %s (HTTP %s)", definition, code)
            ok = False
            continue
        value = json.loads(body).get("value", [])
        if not value:
            log.error("  definition does not exist: %s", definition)
            ok = False
            continue
        options = {o["itemId"] for o in value[0].get("options", [])}
        if option not in options:
            log.error("  option %s not valid for %s", option, definition)
            log.error("     valid: %s", ", ".join(sorted(options)))
            ok = False
    return ok


def choice(definition: str, value: str,
           children: Optional[list[dict[str, Any]]] = None) -> dict[str, Any]:
    """Build a choice setting instance."""
    return {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
        "settingInstance": {
            "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
            "settingDefinitionId": definition,
            "choiceSettingValue": {
                "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
                "value": value,
                "children": children or [],
            },
        },
    }


def child_choice(definition: str, value: str) -> dict[str, Any]:
    """Build a nested choice instance for use inside a parent's children list."""
    return {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
        "settingDefinitionId": definition,
        "choiceSettingValue": {
            "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
            "value": value,
            "children": [],
        },
    }


def child_string(definition: str, value: str) -> dict[str, Any]:
    """Build a nested string instance for use inside a parent's children list."""
    return {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance",
        "settingDefinitionId": definition,
        "simpleSettingValue": {
            "@odata.type": "#microsoft.graph.deviceManagementConfigurationStringSettingValue",
            "value": value,
        },
    }


def child_int(definition: str, value: int) -> dict[str, Any]:
    """Build a nested integer instance for use inside a parent's children list."""
    return {
        "@odata.type": "#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance",
        "settingDefinitionId": definition,
        "simpleSettingValue": {
            "@odata.type": "#microsoft.graph.deviceManagementConfigurationIntegerSettingValue",
            "value": value,
        },
    }


def time_sync_policy() -> dict[str, Any]:
    """Guide step 3.11. NTP client enabled against time.nist.gov."""
    return {
        "name": "Time Synchronization",
        "description": "Synchronises Windows computer clocks against time.nist.gov.",
        "platforms": "windows10",
        "technologies": "mdm",
        "roleScopeTagIds": ["0"],
        "settings": [
            choice(f"{W32}_enable_ntpclient", f"{W32}_enable_ntpclient_1"),
            choice(NTPC, f"{NTPC}_1", children=[
                child_string(f"{NTPC}_w32time_ntpserver", NTP_SOURCE),
                child_choice(f"{NTPC}_w32time_type", f"{NTPC}_w32time_type_ntp"),
                child_int(f"{NTPC}_w32time_crosssitesyncflags", 2),
                child_int(f"{NTPC}_w32time_resolvepeerbackoffminutes", 15),
                child_int(f"{NTPC}_w32time_resolvepeerbackoffmaxtimes", 7),
                child_int(f"{NTPC}_w32time_specialpollinterval", 3600),
                child_int(f"{NTPC}_w32time_ntpclienteventlogflags", 0),
            ]),
        ],
    }


def removable_media_policy() -> dict[str, Any]:
    """Guide step 3.12. Deny write to removable classes, deny execute from removable disks.

    Removable Disks deny-write exists only at user scope in this catalog, so that one
    setting is user-scoped while the rest are device-scoped. The CMMC group holds users,
    so both scopes land.
    """
    return {
        "name": "Removable Media Control",
        "description": ("Denies write access to removable disks, WPD devices, and CD and DVD, "
                        "and denies execution from removable disks."),
        "platforms": "windows10",
        "technologies": "mdm",
        "roleScopeTagIds": ["0"],
        "settings": [
            choice(f"{RS_USER}_removabledisks_denywrite_access_1",
                   f"{RS_USER}_removabledisks_denywrite_access_1_1"),
            choice(f"{RS}_removabledisks_denyexecute_access_2",
                   f"{RS}_removabledisks_denyexecute_access_2_1"),
            choice(f"{RS}_wpddevices_denywrite_access_2",
                   f"{RS}_wpddevices_denywrite_access_2_1"),
            choice(f"{RS}_cdanddvd_denywrite_access_2",
                   f"{RS}_cdanddvd_denywrite_access_2_1"),
        ],
    }


def collect_choices(policy: dict[str, Any]) -> dict[str, str]:
    """Pull every choice definition/value pair out of a policy for pre-flight validation."""
    found: dict[str, str] = {}

    def walk(instance: dict[str, Any]) -> None:
        if "choiceSettingValue" in instance:
            found[instance["settingDefinitionId"]] = instance["choiceSettingValue"]["value"]
            for kid in instance["choiceSettingValue"].get("children", []):
                walk(kid)

    for entry in policy["settings"]:
        walk(entry["settingInstance"])
    return found


def create(policy: dict[str, Any], tok: str, apply: bool) -> Optional[str]:
    """Create the policy and assign it to the CMMC group. Returns the new policy id."""
    log.info("[%s]", policy["name"])
    log.info("    %d top-level settings", len(policy["settings"]))

    if not validate_options(tok, collect_choices(policy)):
        log.error("    option validation failed, not creating this policy")
        return None
    log.info("    all choice options validated against the catalog")

    if not apply:
        log.info("    DRY RUN, would create and assign to the CMMC group")
        return None

    code, body = graph("POST", "/deviceManagement/configurationPolicies", tok, policy)
    if code not in (200, 201):
        log.error("    create failed: HTTP %s %s", code, body[:1200])
        return None
    policy_id = json.loads(body)["id"]
    log.info("    created %s", policy_id)

    assignment = {"assignments": [{
        "target": {"@odata.type": "#microsoft.graph.groupAssignmentTarget",
                   "groupId": CMMC_GROUP}}]}
    code, resp = graph("POST",
                       f"/deviceManagement/configurationPolicies/{policy_id}/assign",
                       tok, assignment)
    if code in (200, 204):
        log.info("    assigned to the CMMC group")
    else:
        log.error("    ASSIGN FAILED: HTTP %s %s", code, resp[:300])
        log.error("    the policy exists but reaches zero devices until this is fixed")
    return policy_id


def main() -> int:
    global CMMC_GROUP
    parser = argparse.ArgumentParser(
        description="Create the Time Synchronization and Removable Media Control policies.")
    parser.add_argument("--cmmc-group", default=CMMC_GROUP,
                        help="Object id of the CMMC group (or set CMMC_GROUP_ID).")
    parser.add_argument("--apply", action="store_true",
                        help="Create the policies. Without this the run is a dry run.")
    parser.add_argument("--only", nargs="+", choices=["time", "media"],
                        help="Build only the named policies.")
    args = parser.parse_args()
    CMMC_GROUP = args.cmmc_group
    if args.apply and not CMMC_GROUP:
        parser.error("--cmmc-group or CMMC_GROUP_ID is required with --apply")

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)-7s %(message)s",
                        datefmt="%H:%M:%S")
    tok = token()

    if not args.apply:
        log.info("DRY RUN. Options are validated but nothing is created.")

    builders = {
        "time": time_sync_policy,
        "media": removable_media_policy,
    }
    selected = args.only or list(builders)

    created = 0
    for name in selected:
        if create(builders[name](), tok, args.apply) or not args.apply:
            created += 1
    log.info("done, %d/%d policies handled", created, len(selected))
    return 0


if __name__ == "__main__":
    sys.exit(main())
