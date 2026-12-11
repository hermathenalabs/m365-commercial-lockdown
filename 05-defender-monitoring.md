# 5. Defender and monitoring

One policy for each of the three sections below. A second policy that sets the same Windows setting to a different value conflicts, and the device applies neither.

Assign each policy to `Company devices`.

## Antivirus

Endpoint security → Antivirus, or the settings catalog names in the table. Tamper protection is on in this policy.

| Setting | Value |
|---------|--------|
| Allow Realtime Monitoring | Allowed |
| Allow Behavior Monitoring | Allowed |
| Allow Cloud Protection | Allowed |
| Cloud Block Level | High |
| Cloud Extended Timeout | 50 |
| Enable Network Protection | Enabled (block mode) |
| PUA Protection | On |
| Allow Script Scanning | Allowed |
| Allow Email Scanning | Allowed |
| Allow Archive Scanning | Allowed |
| Allow Full Scan On Mapped Network Drives | Not allowed |
| Allow Full Scan Removable Drive Scanning | Allowed |
| Signature Update Interval | 4 |
| Check For Signatures Before Running Scan | Enabled |
| Submit Samples Consent | Send safe samples automatically |
| Avg CPU Load Factor | 50 |
| Disable Catchup Full Scan | Disabled |
| Disable Catchup Quick Scan | Disabled |
| TamperProtection | Enabled |

Disable Catchup Full Scan set to Disabled means the catch-up scan runs. The same is true of the quick scan.

Signature Update Interval is hours.

Network protection Block is what produces an Edge page that says the organization blocked a site. When a site has to be reachable, add an allow indicator for that URL. Leave network protection in Block.

Onboard the devices to Defender through the Intune connector. One onboarding profile, assigned to `Company devices`, package type Auto from connector.

In the Defender portal, turn the Intune connection on.

Defender for Business vulnerability management is the vulnerability scan. Review the open vulnerabilities on a schedule. The update ring in Part 3 is how operating-system flaws from that scan get patched.

## Attack surface reduction

Set every rule below to Block.

- Block credential stealing from the Windows local security authority subsystem
- Block executable content from email client and webmail
- Block all Office applications from creating child processes
- Block Office applications from creating executable content
- Block Office applications from injecting code into other processes
- Block JavaScript or VBScript from launching downloaded executable content
- Block execution of potentially obfuscated scripts
- Block Win32 API calls from Office macros
- Block process creations originating from PSExec and WMI commands
- Block untrusted and unsigned processes that run from USB
- Block Adobe Reader from creating child processes
- Block Office communication application from creating child processes
- Block persistence through WMI event subscription
- Block abuse of exploited vulnerable signed drivers
- Use advanced protection against ransomware

## Sentinel

Create a Log Analytics workspace and enable Microsoft Sentinel on it. Set retention to 365 days. That is the retention period for this build.

Connect:

- Microsoft Entra ID, including non-interactive sign-ins
- Azure Activity
- Microsoft Defender XDR

Create a scheduled alert that fires when any of these tables stops arriving. The hours are the gap that counts as a failure for this build.

| Table | Fire when the newest row is older than |
|-------|------------------------------------------|
| SigninLogs | 8 hours |
| AADNonInteractiveUserSignInLogs | 4 hours |
| AzureActivity | 48 hours |
| DeviceEvents | 24 hours |

Review new incidents on a schedule and keep the review record.
