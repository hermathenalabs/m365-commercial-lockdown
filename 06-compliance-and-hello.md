# Part 6. Compliance and Windows Hello

## 6.1 Windows Hello for Business

Windows Hello for Business is on by default for every company Windows computer. Intune applies this setting to every Windows computer when it enrolls, and every company Windows computer enrolls (step 3.2).

1. Intune admin center > **Devices** > **Device onboarding** > **Enrollment** > **Windows** tab > **Windows Hello for Business**.

| Setting | Value |
|---------|-------|
| Configure Windows Hello for Business | Enabled |
| Use a Trusted Platform Module (TPM) | Required |
| Minimum PIN length | 6 |
| PIN expiration (days) | 365 |
| Remember PIN history | 24 |
| Allow biometric authentication | Yes |
| Use enhanced anti-spoofing, when available | Yes |

2. Select **Save**.

Windows Hello for Business is the passkey on the Windows computer. The PIN and face or fingerprint only work on that one computer, because the key lives in the computer's TPM chip.

## 6.2 Mark computers with no compliance policy as not compliant

This is the one company-wide compliance setting. Step 6.3 creates the policy itself.

1. Intune admin center > **Endpoint security** > **Device compliance** > **Compliance policy settings**. This screen is not the same as the one in step 6.3. Microsoft puts the compliance policy settings here and the compliance policies under **Devices**.
2. **Mark devices with no compliance policy assigned as**: **Not compliant**. Select **Save**.

## 6.3 Compliance policy

1. Intune admin center > **Devices** > **Manage devices** > **Compliance** > **Create policy**.
2. **Platform**: **Windows 10 and later**. **Name**: `CMMC Compliance`.

| Section | Setting | Value |
|---------|---------|-------|
| Device Health | Require BitLocker | Require |
| Device Health | Require Secure Boot to be enabled on the device | Require |
| Device Health | Require code integrity | Require |
| System Security | Encryption of data storage on a device | Require |
| System Security | Firewall | Require |
| System Security | Trusted Platform Module (TPM) | Require |
| System Security | Antivirus | Require |
| System Security | Antispyware | Require |
| Defender | Microsoft Defender Antimalware | Require |
| Defender | Microsoft Defender Antimalware security intelligence up-to-date | Require |
| Defender | Real-time protection | Require |

3. Leave the **Password** section at **Not configured**. The screen lock comes from Part 3, and the PIN rules come from step 6.1.
4. **Actions for noncompliance**: **Mark device noncompliant**, schedule **0** days (immediately).
5. **Assignments**: `CMMC`. Select **Create**.

## 6.4 Check every Windows computer

1. Intune admin center > **Devices** > **Windows**.
2. Every Windows computer used by a member of `CMMC` shows **Compliance**: **Compliant**.
3. Fix any computer that is not compliant before step 6.5. A Windows computer that is not compliant cannot sign in after step 6.5.

## 6.5 Turn on CA07

1. Entra admin center > **Entra ID** > **Conditional Access** > **Policies** > **CA07 CMMC compliant computer only**.
2. **Enable policy**: **On**. Select **Save**.
3. Verify: a member of `CMMC` signs in at https://myaccount.microsoft.com from a personal computer. The sign-in is blocked.

From now on, members of `CMMC` use Microsoft 365 only from their compliant Windows computer. Their phones cannot open Microsoft email, OneDrive, SharePoint, or Teams.
