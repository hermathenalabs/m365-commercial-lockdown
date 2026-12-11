# Control mapping

NIST SP 800-171 Rev 2 practices implemented by the settings in this guide. A practice that is not in the table is outside this guide.

Physical security, personnel screening, training content, the incident response plan, and the system security plan are not portal settings. Backup of CUI, transmission of CUI, and CUI stored at rest in the collaboration product are that product's controls. This guide does not implement them.

| Practice | Where it is set |
|----------|-----------------|
| 3.1.1 Authorized access | Entra accounts, the `CUI users` group, Conditional Access |
| 3.1.2 Transaction and function control | Compliant-device grant for `CUI users` and administrator roles |
| 3.1.8 Unsuccessful logon attempts | Account lockout, threshold 3, duration 15 minutes |
| 3.1.9 Privacy and security notices | Logon banner title and text |
| 3.1.10 Session lock | Interactive Logon Machine Inactivity Limit, 900 seconds, and password required on wake |
| 3.1.11 Session termination | Remote Desktop idle limit 15 minutes with end session, SMB idle suspend 15 minutes, and no persistent browser session |
| 3.1.12 Remote access | Multifactor authentication for `CUI users` and administrator roles, and the compliant device |
| 3.1.20 External connections | Cross-tenant outbound B2B blocked by default. An outside tenant is added only when the connection is required |
| 3.3.1 System auditing | The Windows audit policy in Part 3, Entra sign-in logs, Azure Activity, and Defender device events, retained 365 days |
| 3.3.2 User accountability | One named Entra account per person |
| 3.3.4 Audit logging failure | Sentinel alert when sign-in logs, Azure Activity, or Defender device events stop |
| 3.3.7 Authoritative time source | Windows NTP client, server `time.nist.gov` |
| 3.4.2 Security configuration settings | The Intune policies in Parts 3, 4, and 5 |
| 3.4.5 Access restrictions for change | Entra administrator roles, Conditional Access, and the local Administrators group limited to named administrators |
| 3.4.8 Application execution policy | Attack surface reduction in Block, and removable-media deny execute |
| 3.4.9 User-installed software | The CUI user is not a local administrator. Process creation is audited. |
| 3.5.2 Device identification and authentication | Entra sign-in and Windows Hello for Business |
| 3.5.3 Multifactor authentication | Conditional Access requiring multifactor authentication for `CUI users` and administrator roles. Authenticator registered |
| 3.5.6 Identifier inactivity | Accounts with no successful interactive sign-in for 90 days are disabled. The review is recorded |
| 3.5.7 Password complexity | Length 14, complexity enabled |
| 3.5.8 Password reuse | History 24 |
| 3.5.9 Temporary passwords | Minimum age 1 day |
| 3.8.1 Media protection | BitLocker on the endpoint disk, and removable-media deny |
| 3.8.7 Control of removable media | Deny write and deny execute |
| 3.11.2 Vulnerability scan | Defender for Business vulnerability management. Operating-system flaws are patched by the update ring |
| 3.13.9 Network disconnect | SMB idle suspend at 15 minutes, and Remote Desktop sessions end at the idle limit |
| 3.13.11 FIPS-validated cryptography | Allow Fips Algorithm Policy set to Allow |
| 3.13.16 Confidentiality at rest | BitLocker on the managed Windows disk. CUI at rest in the collaboration product is outside this guide |
| 3.14.1 Flaw remediation | One Windows Update ring, quality deadline 7 days |
| 3.14.2 Malicious code protection | Defender real-time protection, network protection Block, attack surface reduction in Block |
| 3.14.4 Update malicious code protection | Signature update interval 4 hours |
| 3.14.5 System scans | Catch-up full scan and catch-up quick scan |
| 3.14.6 Monitor communications | Sentinel, Defender, and the inbound firewall |
