# Part 7. Validation

Run every check. Write down the date, who ran it, and the result for each one. Keep that record for your assessment.

## Sign-in

- [ ] Entra admin center > **Entra ID** > **Overview** > **Properties** > **Manage security defaults** shows **Disabled**.
- [ ] **Conditional Access** > **Policies** shows CA01 to CA08, every one **On**.
- [ ] Every policy excludes `Emergency admins`, and nothing else.
- [ ] **Authentication methods** > **Policies** shows only **Passkey (FIDO2)** and **Temporary Access Pass** turned on.
- [ ] Your Passkey list (step 2.4) shows every employee ticked.
- [ ] A passkey on a phone still signs in with **Microsoft Authenticator** turned off, and the sign-in does not offer a phone approval.
- [ ] Sign in as a regular employee from a new private browser window at https://myaccount.microsoft.com. The sign-in asks for a passkey. A password alone does not get in.
- [ ] Sign in as a member of `CMMC` from a personal computer. The sign-in is blocked.
- [ ] Open **Entra ID** > **Monitoring & health** > **Sign-in logs**, select that blocked sign-in > **Conditional Access** tab. CA07 shows **Failure**.
- [ ] Open a normal sign-in by a member of `CMMC` > **Conditional Access** tab. CA03 and CA07 show **Success**.
- [ ] Each emergency admin account signs in to the Entra admin center with its security key. The Sentinel rule `Emergency admin account signed in` creates an incident within 2 hours.

- [ ] Intune admin center > **Devices** > **Device onboarding** > **Enrollment** > **Windows** tab > **Automatic Enrollment** shows **MDM user scope**: **All**.
- [ ] Intune admin center > **Devices** > **Device onboarding** > **Enrollment** > **Windows** tab > **Windows Hello for Business** shows **Configure Windows Hello for Business**: **Enabled**.

## Windows computer

Run these on one Windows computer used by a member of `CMMC`.

- [ ] Intune admin center shows every policy from Parts 3 to 6 as **Succeeded** for this computer, and the computer as **Compliant**.
- [ ] The employee signs in to Windows with Windows Hello (PIN, face, or fingerprint).
- [ ] The employee is not a local admin: open **Command Prompt**, run `net localgroup administrators`, and the employee's account is not in the list.
- [ ] You wrote down the Windows version, the build, and the FIPS 140 certificate numbers or "not listed" (step 3.13).
- [ ] Leave the computer alone for 10 minutes. The screen locks.
- [ ] The sign-in screen shows `WARNING: AUTHORIZED USE ONLY` and the banner text from Part 3.
- [ ] **Control Panel** > **BitLocker Drive Encryption** shows BitLocker on for drive C:. The recovery key appears in Entra admin center > **Entra ID** > **Devices** > this computer > **BitLocker keys**.
- [ ] Windows Security shows real-time protection on.
- [ ] A USB drive cannot be written to, and a program on it does not run.
- [ ] Word, Excel, and PowerPoint: AutoSave is off, and **Save As** does not offer OneDrive.
- [ ] Documents and Desktop are folders on the local disk, not in OneDrive.
- [ ] Intune admin center shows one update ring for this computer and no conflict.

## Logs

- [ ] Sentinel > **Logs**: `SigninLogs | take 10` returns sign-ins from today.
- [ ] Both Sentinel rules from Part 5 are listed under **Analytics** and **Enabled**.

## Windows computer of an employee outside the `CMMC` group

Run these on one Windows computer used by an employee who is not in the `CMMC` group.

- [ ] Intune admin center > **Devices** > **Windows** lists the computer.
- [ ] The employee signs in to Windows with Windows Hello (PIN, face, or fingerprint).
