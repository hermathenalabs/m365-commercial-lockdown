# Part 3. Windows computers

Steps 3.1, 3.2, and 3.3 apply to every company Windows computer and every employee. The policies from step 3.5 on are assigned only to the `CMMC` group.

## 3.1 Stop employees from becoming local admins

1. Entra admin center > **Entra ID** > **Devices** > **Overview** > **Device settings**.
2. **Registering user is added as local administrator on the device during Microsoft Entra join**: **None**. Select **Save**.

## 3.2 Turn on automatic enrollment

1. Intune admin center > **Devices** > **Device onboarding** > **Enrollment** > **Windows** tab > **Automatic Enrollment**. Every Intune enrollment step in this guide starts at **Devices** > **Device onboarding** > **Enrollment**.
2. **MDM user scope**: **All**. Select **Save**.

Every company Windows computer enrolls in Intune. Intune applies Windows Hello for Business when a computer enrolls (step 6.1), so every employee gets it. The CUI-only policies are assigned to the `CMMC` group, so they still reach only that group.

## 3.3 Set up each Windows computer

Every employee sets up their company Windows computer this way. Each Windows computer runs Windows 11 Pro, fully updated. It starts from Windows setup (new, or reset with **Settings** > **System** > **Recovery** > **Reset this PC** > **Remove everything**). The employee must already have a passkey on a phone or a security key (Part 2, steps 2.3 and 2.4).

Do not use a Temporary Access Pass for this step. CA03 requires **Phishing-resistant MFA**, and a Temporary Access Pass is not on that list, so CA03 refuses it.

1. Employee: in Windows setup, choose **Set up for work or school** and enter your work email address.
2. Employee: at the sign-in choice, select the passkey option, then approve on your phone or touch your security key.
3. Windows joins Microsoft Entra ID and enrolls in Intune by itself. When Windows asks to set up Windows Hello, the employee sets a PIN of at least 6 digits.
4. Verify: Intune admin center > **Devices** > **Windows** lists the Windows computer, and **Primary user** is the employee.

## 3.4 How to create each policy in this part

Unless a section says otherwise:

1. Intune admin center > **Devices** > **Manage devices** > **Configuration** > **Create** > **New policy**.
2. **Platform**: **Windows 10 and later**. **Profile type**: **Settings catalog**. Select **Create**.
3. **Name**: the policy name in the section.
4. **Add settings**: search for each setting name in the table and set the value shown.
5. **Assignments**: `CMMC`. Select **Create**.

Never create a second policy that sets one of these settings to a different value. Intune applies neither value when two policies disagree.

Setting names below are the names in the Intune settings catalog.

## 3.5 Windows Hardening

Policy name: `Windows Hardening`.

| Setting | Value |
|---------|-------|
| Interactive Logon Machine Inactivity Limit | 600 |
| Require a password when a computer wakes (on battery) | Enabled |
| Require a password when a computer wakes (plugged in) | Enabled |
| Network Security LAN Manager Authentication Level | Send LM and NTLMv2 responses only. Refuse LM and NTLM |
| Network Security Do Not Store LAN Manager Hash Value On Next Password Change | Enable |
| Configure SMB v1 server | Disabled |
| Configure SMB v1 client driver | Enabled |
| Configure MrxSmb10 driver | Disable driver (recommended) |
| Apply UAC restrictions to local accounts on network logons | Enabled |
| User Account Control Behavior Of The Elevation Prompt For Standard Users | Automatically deny elevation requests |
| Turn off multicast name resolution | Enabled |
| Set the default behavior for AutoRun | Enabled |
| Default AutoRun Behavior | Do not execute any autorun commands |
| Include command line in process creation events | Enabled |
| Allow Internet Sharing | Block |

600 is seconds, which is 10 minutes. **Interactive Logon Machine Inactivity Limit** is the setting that locks the screen. Microsoft's description: when a session is idle longer than this limit, "the screen saver will run, locking the session." No other policy in this guide sets the screen lock.

The LAN Manager value is Microsoft's label for level 5, the level that refuses LM and NTLM. The words "Send LM" are part of that label.

## 3.6 Logon banner

Policy name: `Logon Banner`.

| Setting | Value |
|---------|-------|
| Interactive Logon Message Title For Users Attempting To Log On | `WARNING: AUTHORIZED USE ONLY` |
| Interactive Logon Message Text For Users Attempting To Log On | `This is a [Company] information system. It is used to reach Controlled Unclassified Information. Use of this system may be monitored, recorded, and audited. Unauthorized use is prohibited and subject to criminal and civil penalties. Use of this system means you consent to monitoring and recording.` |

Replace `[Company]` with your company's legal name.

## 3.7 Password Policy

Policy name: `Password Policy`. These rules cover passwords on the Windows computer itself.

| Setting | Value |
|---------|-------|
| Minimum Password Length | 14 |
| Password Complexity | 1 |
| Password History Size | 24 |
| Maximum Password Age | 365 |
| Minimum Password Age | 1 |

## 3.8 Account Lockout

Policy name: `Account Lockout`.

| Setting | Value |
|---------|-------|
| Account Lockout Policy | Threshold 3, duration 15, reset counter after 15 |
| Allow Administrator Lockout | 1 |

## 3.9 Session Termination

Policy name: `Session Termination`.

| Setting | Value |
|---------|-------|
| Set time limit for active but idle Remote Desktop Services sessions | Enabled |
| Idle session limit | 15 minutes |
| End session when time limits are reached | Enabled |
| Microsoft Network Server Amount Of Idle Time Required Before Suspending Session | 15 |

These end an idle Remote Desktop session and pause an idle file-sharing (SMB) session after 15 minutes.

## 3.10 Audit Policy

Policy name: `Audit Policy`.

| Setting | Value |
|---------|-------|
| Account Logon Audit Credential Validation | Success+ Failure |
| Account Logon Logoff Audit Account Lockout | Failure |
| Account Logon Logoff Audit Logon | Success+ Failure |
| Account Logon Logoff Audit Logoff | Success |
| Audit Other Logon Logoff Events | Success+Failure |
| Audit Special Logon | Success+Failure |
| Account Management Audit Computer Account Management | Success+ Failure |
| Account Management Audit Other Account Management Events | Success+ Failure |
| Audit Security Group Management | Success+Failure |
| Audit User Account Management | Success+Failure |
| Audit Authentication Policy Change | Success+Failure |
| Audit Changes to Audit Policy | Success+Failure |
| Detailed Tracking Audit Process Creation | Success |
| Object Access Audit Removable Storage | Success+ Failure |
| Privilege Use Audit Sensitive Privilege Use | Success+ Failure |
| System Audit Security State Change | Success |
| System Audit System Integrity | Success+ Failure |

The values are written the way the catalog writes them, including the space in "Success+ Failure".

## 3.11 Time Synchronization

Policy name: `Time Synchronization`.

| Setting | Value |
|---------|-------|
| Enable Windows NTP Client | Enabled |
| Configure Windows NTP Client | Enabled |
| NtpServer | `time.nist.gov,0x9` |
| Type | NTP |
| SpecialPollInterval | 3600 |

## 3.12 Removable Media Control

Policy name: `Removable Media Control`. Enabled means the block is on.

| Setting | Value |
|---------|-------|
| Removable Disks: Deny write access (User) | Enabled |
| Removable Disks: Deny execute access | Enabled |
| WPD Devices: Deny write access | Enabled |
| CD and DVD: Deny write access | Enabled |

## 3.13 FIPS algorithm policy, and record your Windows version

Policy name: `FIPS Algorithm Policy`.

| Setting | Value |
|---------|-------|
| Allow Fips Algorithm Policy | Allow |

This tells Windows to use only FIPS-approved algorithms in programs that check this setting. It does not make Windows a FIPS-validated product. Microsoft's FIPS 140 validation covers named Windows releases, so the version of Windows you run decides the answer for requirement 3.13.11.

Do this on one Windows computer, then on each other Windows version you run:

1. Select **Start**, type `winver`, and press Enter. Write down the **Version** and the **OS Build**.
2. Open Microsoft's Windows FIPS 140 validation page: https://learn.microsoft.com/en-us/windows/security/security-foundations/certification/fips-140-validation
3. Find your Windows release in the list. If it is listed, write the module certificate numbers from that row in your System Security Plan.
4. If your Windows release is not listed, write that in your System Security Plan. Requirement 3.13.11 is not met for those computers until Microsoft validates your release.

## 3.14 BitLocker

This one is not a settings catalog policy.

1. Intune admin center > **Endpoint security** > **Disk encryption** > **Create Policy**.
2. **Platform**: **Windows**. **Profile**: **BitLocker**. **Name**: `BitLocker Encryption`.

| Setting | Value |
|---------|-------|
| Require Device Encryption | Enabled |
| Allow Warning For Other Disk Encryption | Disabled |
| Allow Standard User Encryption | Enabled |
| Choose drive encryption method and cipher strength (Windows 10 [Version 1511] and later) | Enabled |
| Select the encryption method for operating system drives | XTS-AES 256-bit |
| Select the encryption method for fixed data drives | XTS-AES 256-bit |
| Select the encryption method for removable data drives | AES-CBC 256-bit |
| Choose how BitLocker-protected operating system drives can be recovered | Enabled |
| Save BitLocker recovery information to AD DS for operating system drives | True |
| Do not enable BitLocker until recovery information is stored to AD DS for operating system drives | True |

3. **Assignments**: `CMMC`. Select **Create**.

## 3.15 Windows Update

1. Intune admin center > **Devices** > **By platform** > **Windows** > **Manage updates** > **Windows updates** > **Update rings** tab > **Create profile**.
2. **Name**: `Windows Update Ring`.

| Setting | Value |
|---------|-------|
| Microsoft product updates | Allow |
| Windows drivers | Allow |
| Quality update deferral period (days) | 0 |
| Feature update deferral period (days) | 0 |
| Automatic update behavior | Auto install at maintenance time |
| Use deadline settings | Allow |
| Deadline for feature updates | 30 |
| Deadline for quality updates | 7 |
| Grace period | 2 |

3. **Assignments**: `CMMC`. Select **Create**.

Assign only one update ring to each Windows computer.
