# 3. Endpoint

Intune admin center. Platform Windows 10 and later. Settings catalog, except where a section names an endpoint security template.

Assign the device policies in this part to `Company devices`. Assign nothing in this part twice. A device with two update rings reports a conflict and applies neither deadline. The same is true of two policies that set one Windows setting to two values.

## Enrollment

Devices → Windows → Enrollment → Automatic enrollment. Set the MDM user scope to the users who receive laptops.

Windows Hello for Business on that enrollment profile:

| Setting | Value |
|---------|--------|
| Configure Windows Hello for Business | Enabled |
| TPM | Preferred |
| Minimum PIN length | 6 |
| Biometrics | Yes |
| Anti-spoofing | Yes |

Enroll the device and confirm the CUI user is the primary user before you enable the compliant-device policy from Part 2.

## Local administrators

Endpoint security → Account protection → Local user group membership.

| Setting | Value |
|---------|--------|
| Local group | Administrators |
| Group and user action | Add (Replace) |
| User selection type | Manual |

Members are the built-in local Administrator account and the Microsoft Entra joined device local administrator role. Look up that role's SID on a joined device. It starts with `S-1-12-1-`. Do not add the CUI user. Add (Replace) removes everyone you do not list, so the person who enrolled the PC is no longer a local administrator.

Keep the built-in Administrator account in the group. Windows will not apply a policy that removes it.

## Logon banner

| Setting | Value |
|---------|--------|
| Interactive Logon Message Title For Users Attempting To Log On | `WARNING: AUTHORIZED USE ONLY` |
| Interactive Logon Message Text For Users Attempting To Log On | `This is a [Organization] information system. This system contains Controlled Unclassified Information, including export-controlled information. Use of this system may be monitored, recorded, and audited. Unauthorized use is prohibited and subject to criminal and civil penalties. Use of this system constitutes consent to monitoring and recording.` |

Replace `[Organization]` with the legal name. Keep the monitoring and consent sentences.

## Password and lockout

| Setting | Value |
|---------|--------|
| Minimum Password Length | 14 |
| Password Complexity | Enabled |
| Password History Size | 24 |
| Maximum Password Age | 365 |
| Minimum Password Age | 1 |
| Account lockout threshold | 3 |
| Account lockout duration | 15 minutes |
| Reset account lockout counter after | 15 minutes |
| Allow Administrator Lockout | Enabled |

The lockout values are the three fields of Account Lockout Policy: threshold 3, duration 15, reset 15.

## Session lock

This is the interactive screen lock. The value is seconds. 900 seconds is 15 minutes.

| Setting | Value |
|---------|--------|
| Interactive Logon Machine Inactivity Limit | 900 |
| Require a password when a computer wakes (on battery) | Enabled |
| Require a password when a computer wakes (plugged in) | Enabled |

After 15 minutes with no input, Windows locks the session and the lock screen hides what was on the display. Waking the PC requires the password. Do not also set Max Inactivity Time Device Lock. A second policy on the same lock conflicts with this one.

## Session termination

These end a Remote Desktop session and an idle SMB session. They do not lock the interactive screen. The screen lock is the section above.

| Setting | Value |
|---------|--------|
| Set time limit for active but idle Remote Desktop Services sessions | Enabled |
| Idle session limit | 15 minutes |
| End session when time limits are reached | Enabled |
| Microsoft Network Server Amount Of Idle Time Required Before Suspending Session | 15 |

End session when time limits are reached is required. Without it, Windows disconnects the Remote Desktop session and leaves it open.

## BitLocker

Endpoint security → Disk encryption.

| Setting | Value |
|---------|--------|
| Require Device Encryption | Enabled |
| Allow Standard User Encryption | Enabled |
| Allow Warning For Other Disk Encryption | Disabled |
| Choose drive encryption method and cipher strength (Windows 10 [Version 1511] and later) | Enabled |
| Encryption method for operating system drives | XTS-AES 256-bit |
| Encryption method for fixed data drives | XTS-AES 256-bit |
| Encryption method for removable data drives | AES-CBC 256-bit |
| Backup Directory | Backup the password to Microsoft Entra ID only |

Encryption starts at the next reboot. The recovery key in Entra ID unlocks the disk. It is not a copy of CUI.

## FIPS

| Setting | Value |
|---------|--------|
| Allow Fips Algorithm Policy | Allow |

## Audit and time

One audit policy. Set each row.

| Setting | Value |
|---------|--------|
| Account Logon Audit Credential Validation | Success and failure |
| Account Logon Logoff Audit Logon | Success and failure |
| Account Logon Logoff Audit Logoff | Success and failure |
| Account Management Audit Other Account Management Events | Success and failure |
| Account Management Audit Computer Account Management | Success and failure |
| Audit User Account Management | Success and failure |
| Audit Security Group Management | Success and failure |
| Audit Changes to Audit Policy | Success and failure |
| Audit Authentication Policy Change | Success and failure |
| Detailed Tracking Audit Process Creation | Success |
| Object Access Audit Removable Storage | Success and failure |
| Privilege Use Audit Sensitive Privilege Use | Success and failure |
| System Audit IPsec Driver | Success and failure |
| System Audit Security State Change | Success |
| System Audit System Integrity | Success and failure |

Windows Time, in the same policy or its own:

| Setting | Value |
|---------|--------|
| Enable Windows NTP Client | Enabled |
| Configure Windows NTP Client | Enabled |
| NtpServer | `time.nist.gov,0x9` |
| Type | NTP |

## Removable media

Set each of these to Enabled. Enabled means the deny is in force.

| Setting | Value |
|---------|--------|
| Removable Disks: Deny write access | Enabled |
| Removable Disks: Deny execute access | Enabled |
| WPD Devices: Deny write access | Enabled |
| CD and DVD: Deny write access | Enabled |
| Floppy Drives: Deny write access | Enabled |
| Tape Drives: Deny write access | Enabled |

Deny write access for removable disks is a user setting. The others are device settings.

## Windows Update

One update ring, assigned to `Company devices`, and to no other group.

| Setting | Value |
|---------|--------|
| Quality update deferral | 0 days |
| Quality update deadline | 7 days |
| Grace period | 2 days |
| Feature update deadline | 30 days |
| Automatic behavior | Auto install at maintenance time |
| Microsoft Update | Off |

The 7-day quality deadline is the remediation window for this build. Do not assign a second ring.

## Firewall

One Microsoft Defender firewall policy, assigned to `Company devices`. Inbound action Block on the domain, private, and public profiles. Outbound action Allow. Do not open a port for a single user without a named rule.
