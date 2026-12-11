# 7. Validation

Do this on one CUI user's laptop after the policies have synced. Intune status Succeeded is the first check. The device is the second.

## Identity

- Security Defaults is off.
- The five Conditional Access policies are On.
- The break-glass account is excluded from each of them.
- A member of `CUI users` with no enrolled device is blocked once the compliant-device policy is On.
- That user has completed one Microsoft Authenticator registration, and a sign-in asks for it.
- The user is not a member of the local Administrators group.

## Device

- The screen locks after 15 minutes with no input, the lock screen hides the session, and waking the PC requires the password.
- BitLocker is encrypting or finished, and the recovery key is in Entra ID.
- The sign-in screen shows `WARNING: AUTHORIZED USE ONLY` and the banner text from Part 3.
- Real-time protection is on. Tamper protection is on. Network protection is Block.
- Office Save As does not list OneDrive. AutoSave is off in Word, Excel, and PowerPoint.
- Documents and Desktop are still local folders.
- A USB drive cannot be written, and a program cannot be started from it.
- Windows Update shows the single ring from Part 3. Intune does not report a second ring in conflict.

## Logs

In the Sentinel workspace, these tables each have rows from the last day: SigninLogs, AADNonInteractiveUserSignInLogs, AzureActivity, and DeviceEvents.

The alert from Part 5 exists, and it covers all four tables.

## External tenants

Outbound B2B collaboration on the default cross-tenant settings is Block.

## CUI

A test file saved from Word does not land in OneDrive or SharePoint. Delete the test file when you are done.
