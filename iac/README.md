# Deploy scripts

Microsoft changes its menus often, so some names and paths may differ from what you see.

These scripts create the guide's Intune policies and Sentinel rules with code instead of clicks. Each one builds what the guide builds, with the same names and the same values. Every policy is assigned to the `CMMC` group and to nothing else. Follow the guide in the [main README](../README.md) to understand each setting. Use this page to run the scripts.

Each script changes only the Microsoft 365 it is signed in to. Read the dry-run output of every script before you let it write.

## Before you start

1. Create the `CMMC` group (Part 1, step 1.2) and write down its object id.
2. For the Sentinel script, create the workspace (Part 5, step 5.6) and write down its resource group and the subscription id.
3. Install the tools in the next section.
4. Run `az login --tenant <your tenant id>` as an admin.
5. Change to this folder: `cd iac`.

## Tools to install

| Tool | Used by |
|------|---------|
| Azure CLI (`az`) | Every `.py` script, `intune-assign.sh`, `intune-phase1-deploy.sh` |
| Python 3 | Every `.py` script, `intune-assign.sh` |
| curl and jq | `intune-assign.sh`, `intune-phase1-deploy.sh` |
| PowerShell 7 (`pwsh`) | Every `.ps1` script |
| `Microsoft.Graph.Authentication` | `intune-phase1-deploy.ps1`, `intune-logon-banner.ps1`, `intune-inventory.ps1` |
| `Az.Accounts` | `sentinel-post-onboarding.ps1` |

Install a PowerShell module with `Install-Module <name> -Scope CurrentUser`.

The PowerShell scripts that use `Microsoft.Graph.Authentication` open a Microsoft sign-in page. Sign in with an Intune administrator account.

## What each script does

| Script | What it does |
|--------|--------------|
| `intune-phase1-deploy.sh` | Creates five policies and assigns them to the `CMMC` group: `CMMC Compliance` (6.3), `Windows Update Ring` (3.15), `Windows Firewall` (5.5), `Defender Antivirus` (5.3), and `Attack Surface Reduction` (5.4, all 15 rules on Block). |
| `intune-phase1-deploy.ps1` | The same five policies as `intune-phase1-deploy.sh`, in PowerShell. Run one of the two, not both. Skips a policy that already exists by name. |
| `intune-logon-banner.ps1` | Creates `Logon Banner` (3.6) with the guide's words and your company name, and assigns it to the `CMMC` group. |
| `cmmc-build-policies.py` | Creates `Time Synchronization` (3.11) and `Removable Media Control` (3.12) and assigns them to the `CMMC` group. |
| `enable-fips-policy.py` | Creates `FIPS Algorithm Policy` (3.13) and assigns it to the `CMMC` group. |
| `cmmc-remediate.py` | Runs one of four steps. Step 1 assigns `BitLocker Encryption` (3.14) to the `CMMC` group. Step 2 sets Windows Hello for Business (6.1). Step 3 creates `Block Known Folder Move` (4.1). Step 4 creates `Office Cloud Save` (4.2). |
| `cmmc-execute.py` | Assigns `Password Policy` (3.7) to the `CMMC` group. Sets three audit settings in `Audit Policy` (3.10) to Success+Failure. Saves `Audit Policy` to a file before it changes it. |
| `intune-assign.sh` | Assigns seven policies to the `CMMC` group: `Audit Policy`, `Password Policy`, `Windows Hardening`, `BitLocker Encryption`, `Defender Antivirus`, `Attack Surface Reduction`, and `CMMC Compliance`. With `--remove`, removes that group's assignment. |
| `intune-inventory.ps1` | Read-only. Prints FOUND or MISSING for each policy the guide creates. Changes nothing. |
| `sentinel-post-onboarding.ps1` | Sets workspace log retention to 365 days (5.6) and creates the two Sentinel alert rules (5.7). |

Five guide items have no script. You build them by hand in the guide: `Windows Hardening` (3.5), `Password Policy` (3.7), `Audit Policy` (3.10), `BitLocker Encryption` (3.14), and `Defender Onboarding` (5.2). The scripts above assign the first four, and `cmmc-execute.py` edits `Audit Policy`, so build them first.

The settings catalog policies in `intune-phase1-deploy.sh`, `intune-phase1-deploy.ps1`, and `cmmc-build-policies.py` use setting names that come from Microsoft's catalog. Run each one without writing first. If Intune rejects a name, fix it in the Intune admin center from the guide's table, and run `intune-inventory.ps1` to confirm.

## Order to run them

1. Build `Windows Hardening`, `Password Policy`, `Audit Policy`, and `BitLocker Encryption` by hand (steps 3.5, 3.7, 3.10, 3.14).
2. `intune-phase1-deploy.sh --dry-run`, then `intune-phase1-deploy.sh`. Or the `.ps1` with `-DryRun`, then without it.
3. `intune-logon-banner.ps1 -DryRun`, then without `-DryRun`.
4. `cmmc-build-policies.py`, then `cmmc-build-policies.py --apply`.
5. `enable-fips-policy.py --dry-run`, then `--create`, then `--verify`.
6. `cmmc-remediate.py --step 2`, `--step 3`, `--step 4`, each first without `--apply` and then with `--apply`.
7. `cmmc-execute.py`, then `cmmc-execute.py --apply`.
8. `intune-assign.sh`, then `intune-assign.sh --apply`.
9. `cmmc-remediate.py --step 1`, then `--step 1 --apply`.
10. `intune-inventory.ps1`. Every line should say FOUND.
11. After Part 5, step 5.6: `sentinel-post-onboarding.ps1 -DryRun`, then without `-DryRun`.

## Parameters for each script

Set a value with `export NAME=value` before you run the script, or pass the flag shown.

| Script | Parameters |
|--------|------------|
| `intune-phase1-deploy.sh` | `TENANT_ID` and `CMMC_GROUP_ID`. `--dry-run`. `CLIENT_ID` and `CLIENT_SECRET` only when you sign in as an app instead of with `az login`. |
| `intune-phase1-deploy.ps1` | `-TenantId`, `-CmmcGroupId`. `-DryRun`, `-Remove`. |
| `intune-logon-banner.ps1` | `-TenantId`, `-CmmcGroupId`, `-CompanyName` (your company's legal name). `-DryRun`, `-Remove`. |
| `cmmc-build-policies.py` | `CMMC_GROUP_ID` or `--cmmc-group`, required with `--apply`. `--only time media` builds one of them. `--apply`. |
| `enable-fips-policy.py` | `CMMC_GROUP_ID` or `--cmmc-group`. One of `--dry-run`, `--create`, `--verify`. |
| `cmmc-remediate.py` | `--step <1 to 4>`. `CMMC_GROUP_ID` or `--cmmc-group`. `--apply`. |
| `cmmc-execute.py` | `CMMC_GROUP_ID` or `--cmmc-group`. `AUDIT_POLICY_ID` or `--audit-policy` (the object id of `Audit Policy`). `POLICY_PASSWORD` or `--password-policy` (the object id of `Password Policy`). `--apply`. |
| `intune-assign.sh` | `CMMC_GROUP_ID` or `--group`. `POLICY_AUDIT`, `POLICY_PASSWORD`, `POLICY_HARDENING`, `POLICY_BITLOCKER`, `POLICY_DEFENDER`, `POLICY_ASR`, `POLICY_COMPLIANCE` (the object id of each policy). `--policies audit,hardening` picks some of them. `--remove`, `--apply`. |
| `intune-inventory.ps1` | `-TenantId` |
| `sentinel-post-onboarding.ps1` | `-TenantId`, `-SubscriptionId`, `-ResourceGroup`. `-WorkspaceName` is `cui-logs` unless you change it. `-DryRun`, `-Remove`. |

## Dry run

A dry run shows what the script would change and changes nothing.

| Script | Dry run |
|--------|---------|
| `intune-phase1-deploy.sh` | Add `--dry-run`. |
| `intune-phase1-deploy.ps1`, `intune-logon-banner.ps1`, `sentinel-post-onboarding.ps1` | Add `-DryRun`. |
| `cmmc-build-policies.py`, `cmmc-execute.py`, `cmmc-remediate.py`, `intune-assign.sh` | Leave off `--apply`. |
| `enable-fips-policy.py` | Use `--dry-run`. |
| `intune-inventory.ps1` | Not needed. It only reads. |

## Roll back

| Script | How to roll back |
|--------|------------------|
| `intune-assign.sh` | Run `intune-assign.sh --remove`, check the output, then run it again with `--apply`. |
| `intune-phase1-deploy.sh`, `intune-phase1-deploy.ps1` | Run `intune-phase1-deploy.ps1` with `-Remove`. It deletes the five policies by name, whichever script made them. |
| `intune-logon-banner.ps1` | Run it again with `-Remove`. It deletes `Logon Banner`. |
| `sentinel-post-onboarding.ps1` | Run it again with `-Remove`. It deletes the two alert rules. Retention stays at 365 days. |
| Every other script | No roll back. Delete or change what it created in the Intune admin center or Sentinel. |

[Back to the main README](../README.md)
