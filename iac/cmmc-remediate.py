#!/usr/bin/env python3
"""Run the four steps that assign or switch on guide settings.

Each step is independent and safe to run again. Run them one at a time and read the
output before moving on. Requires the current az login.

Set the CMMC group first (or pass --cmmc-group):

    export CMMC_GROUP_ID=<object id of the CMMC group>

Steps:
    1  Assign the BitLocker Encryption policy (guide step 3.14) to the CMMC group.
    2  Turn on Windows Hello for Business for every company Windows computer (guide step 6.1).
    3  Create Block Known Folder Move (guide step 4.1) and assign it to the CMMC group.
    4  Create Office Cloud Save (guide step 4.2) and assign it to the CMMC group.

Usage:
    python3 cmmc-remediate.py --step 1
    python3 cmmc-remediate.py --step 1 --apply
Without --apply the script prints what it would send and changes nothing.
"""
from __future__ import annotations

import argparse
import json
import logging
import os
import subprocess
import urllib.error
import urllib.request
from typing import Any, Optional

LOG = logging.getLogger("remediate")

CMMC_GROUP = os.environ.get("CMMC_GROUP_ID", "")  # object id of the CMMC group
GRAPH = "https://graph.microsoft.com/beta/"


def token() -> str:
    """Return a Graph access token via the active az session."""
    out = subprocess.run(
        ["az", "account", "get-access-token", "--resource", "https://graph.microsoft.com",
         "--query", "accessToken", "-o", "tsv"],
        capture_output=True, text=True, check=True)
    return out.stdout.strip()


def call(method: str, url: str, tok: str, body: Optional[dict] = None,
         apply: bool = False) -> Any:
    """Issue a Graph request. Read methods always run; writes need --apply."""
    write = method.upper() in {"POST", "PATCH", "PUT", "DELETE"}
    if write and not apply:
        LOG.info("DRY RUN %s %s", method, url)
        LOG.info("payload: %s", json.dumps(body, indent=1) if body else "(none)")
        return None
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(
        url, data=data, method=method.upper(),
        headers={"Authorization": "Bearer " + tok, "Content-Type": "application/json"})
    try:
        resp = urllib.request.urlopen(req)
        raw = resp.read()
        LOG.info("%s %s -> %s", method.upper(), url.split("/")[-1][:60], resp.status)
        return json.loads(raw) if raw else None
    except urllib.error.HTTPError as exc:
        LOG.error("%s %s -> %s %s", method.upper(), url, exc.code, exc.read().decode()[:400])
        raise


def assignment_body() -> dict:
    """Assignment of one policy to the CMMC group."""
    return {"assignments": [{"target": {
        "@odata.type": "#microsoft.graph.groupAssignmentTarget",
        "groupId": CMMC_GROUP}}]}


def find_policy(tok: str, name: str) -> dict:
    """Return the settings-catalog policy named exactly name."""
    pols = call("GET", GRAPH + "deviceManagement/configurationPolicies?$select=id,name", tok)
    hits = [p for p in pols["value"] if p["name"] == name]
    if len(hits) != 1:
        raise SystemExit(f"expected 1 policy named {name!r}, found {len(hits)}")
    return hits[0]


def step1(tok: str, apply: bool) -> None:
    """Assign BitLocker Encryption to the CMMC group."""
    pol = find_policy(tok, "BitLocker Encryption")
    LOG.info("policy: %s (%s)", pol["name"], pol["id"])
    call("POST", GRAPH + f"deviceManagement/configurationPolicies('{pol['id']}')/assign", tok,
         assignment_body(), apply)


def step2(tok: str, apply: bool) -> None:
    """Enable Windows Hello for Business. THIS AFFECTS SIGN-IN. Watch it land."""
    cfgs = call("GET", GRAPH + "deviceManagement/deviceEnrollmentConfigurations", tok)
    whfb = [c for c in cfgs["value"] if "WindowsHello" in c.get("@odata.type", "")]
    if not whfb:
        raise SystemExit("no Windows Hello for Business enrollment configuration found")
    cfg = whfb[0]
    LOG.info("current state=%s tpm=%s pin=%s expiry=%s history=%s biometric=%s antispoof=%s",
             cfg.get("state"), cfg.get("securityDeviceRequired"),
             cfg.get("pinMinimumLength"), cfg.get("pinExpirationInDays"),
             cfg.get("pinPreviousBlockCount"), cfg.get("unlockWithBiometricsEnabled"),
             cfg.get("enhancedBiometricsState"))
    body = {
        "@odata.type": cfg["@odata.type"],
        "state": "enabled",                    # guide 6.1: Configure Windows Hello for Business = Enabled
        "securityDeviceRequired": True,        # guide 6.1: Use a Trusted Platform Module (TPM) = Required
        "pinMinimumLength": 6,                 # guide 6.1: Minimum PIN length = 6
        "pinExpirationInDays": 365,            # guide 6.1: PIN expiration (days) = 365
        "pinPreviousBlockCount": 24,           # guide 6.1: Remember PIN history = 24
        "unlockWithBiometricsEnabled": True,   # guide 6.1: Allow biometric authentication = Yes
        "enhancedBiometricsState": "enabled",  # guide 6.1: Use enhanced anti-spoofing = Yes
    }
    call("PATCH", GRAPH + f"deviceManagement/deviceEnrollmentConfigurations('{cfg['id']}')",
         tok, body, apply)


def create_catalog_policy(tok: str, name: str, body: dict, apply: bool) -> None:
    """Create a settings-catalog policy unless one with this name exists, then assign it."""
    existing = call("GET", GRAPH + "deviceManagement/configurationPolicies?$select=id,name", tok)
    if any(p["name"] == name for p in existing["value"]):
        LOG.info("policy %r already exists; nothing to do", name)
        return
    created = call("POST", GRAPH + "deviceManagement/configurationPolicies", tok, body, apply)
    if apply and created:
        call("POST",
             GRAPH + f"deviceManagement/configurationPolicies('{created['id']}')/assign", tok,
             assignment_body(), apply)


def step3(tok: str, apply: bool) -> None:
    """Block OneDrive Known Folder Move so a Save As cannot sync CUI into Microsoft 365."""
    name = "Block Known Folder Move"
    body = {
        "name": name,
        "description": ("Prevents Windows known folders being moved or redirected to OneDrive, "
                        "so a Save As into Documents or Desktop cannot sync into Microsoft 365."),
        "platforms": "windows10",
        "technologies": "mdm",
        "roleScopeTagIds": ["0"],
        "settings": [
            {"@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
             "settingInstance": {
                 "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
                 "settingDefinitionId": "device_vendor_msft_policy_config_onedrivengscv2~policy~onedrivengsc_blockknownfoldermove",
                 "choiceSettingValue": {
                     "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
                     "value": "device_vendor_msft_policy_config_onedrivengscv2~policy~onedrivengsc_blockknownfoldermove_1",
                     "children": []}}},
        ],
    }
    create_catalog_policy(tok, name, body, apply)


def _choice(defn: str, value: str) -> dict:
    """Build a settings-catalog choice setting instance."""
    return {"@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
            "settingInstance": {
                "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
                "settingDefinitionId": defn,
                "choiceSettingValue": {
                    "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
                    "value": value, "children": []}}}


def step4(tok: str, apply: bool) -> None:
    """Remove OneDrive and SharePoint as save targets inside the Office apps.

    Polarity is counterintuitive: "Show OneDrive Sign In" is set to Disabled, and
    "Turn off AutoSave by default" is set to Enabled.
    """
    OFFICE = "user_vendor_msft_policy_config_office16v2~policy~l_microsoftofficesystem"
    settings = [
        # Show OneDrive Sign In (User) = Disabled
        _choice(f"{OFFICE}~l_miscellaneous437_l_showskydrivesignin",
                f"{OFFICE}~l_miscellaneous437_l_showskydrivesignin_0"),
        # Turn off AutoSave by default in Word, Excel, PowerPoint (User) = Enabled. The Enabled
        # option has a REQUIRED child setting, set to AutoSave Is Off By Default.
        *[{"@odata.type": "#microsoft.graph.deviceManagementConfigurationSetting",
           "settingInstance": {
               "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
               "settingDefinitionId": f"{OFFICE}~l_autosave_l_autosavedefaultoff{app}",
               "choiceSettingValue": {
                   "@odata.type": "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
                   "value": f"{OFFICE}~l_autosave_l_autosavedefaultoff{app}_1",
                   "children": [{
                       "@odata.type":
                           "#microsoft.graph.deviceManagementConfigurationChoiceSettingInstance",
                       "settingDefinitionId":
                           f"{OFFICE}~l_autosave_l_autosavedefaultoff{app}"
                           "_l_autosavedefaultsettingenum",
                       "choiceSettingValue": {
                           "@odata.type":
                               "#microsoft.graph.deviceManagementConfigurationChoiceSettingValue",
                           "value": f"{OFFICE}~l_autosave_l_autosavedefaultoff{app}"
                                    "_l_autosavedefaultsettingenum_2",  # AutoSave Is Off By Default
                           "children": []}}]}}}
          for app in ("word", "excel", "powerpoint")],
        # Disable user from setting personal site as default location (User) = Enabled
        _choice(f"{OFFICE}~l_gloabloptions~l_customize~l_sharedworkspace"
                "_l_disableuserfromsettingpersonalsiteasdefaultlocation",
                f"{OFFICE}~l_gloabloptions~l_customize~l_sharedworkspace"
                "_l_disableuserfromsettingpersonalsiteasdefaultlocation_1"),
    ]
    name = "Office Cloud Save"
    body = {
        "name": name,
        "description": ("Removes OneDrive and SharePoint as save targets in the Office apps and "
                        "turns AutoSave off, so CUI cannot be saved to "
                        "Microsoft cloud storage from within Word, Excel or PowerPoint."),
        "platforms": "windows10",
        "technologies": "mdm",
        "roleScopeTagIds": ["0"],
        "settings": settings,
    }
    create_catalog_policy(tok, name, body, apply)


STEPS = {
    1: ("Assign BitLocker Encryption to the CMMC group", step1),
    2: ("Turn on Windows Hello for Business (AFFECTS SIGN-IN)", step2),
    3: ("Create Block Known Folder Move", step3),
    4: ("Create Office Cloud Save", step4),
}


def main() -> None:
    global CMMC_GROUP
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--step", type=int, required=True, choices=sorted(STEPS))
    parser.add_argument("--apply", action="store_true",
                        help="actually send the change; omit for a dry run")
    parser.add_argument("--cmmc-group", default=CMMC_GROUP,
                        help="Object id of the CMMC group (or set CMMC_GROUP_ID).")
    args = parser.parse_args()
    CMMC_GROUP = args.cmmc_group
    if args.step != 2 and not CMMC_GROUP:
        parser.error("missing: --cmmc-group / CMMC_GROUP_ID")
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")

    label, fn = STEPS[args.step]
    LOG.info("step %d: %s%s", args.step, label, "" if args.apply else "  [DRY RUN]")
    fn(token(), args.apply)
    LOG.info("step %d done", args.step)


if __name__ == "__main__":
    main()
