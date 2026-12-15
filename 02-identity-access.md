# Part 2. Sign-in

**Why:** Security Defaults lets Microsoft decide when a regular employee is asked for a second factor, so you cannot prove multifactor sign-in on every login, and it cannot block personal computers or require passkeys. Conditional Access policies do all three, and Business Premium includes them. Microsoft does not let both run at once, so Security Defaults goes off in this part, and the order below keeps the time without a second factor as short as Microsoft allows.

## 2.1 Create the "Passkey setup" authentication strength

This lets an employee use a Temporary Access Pass only to register a passkey, and nowhere else. It also lets an employee register another passkey with a passkey they already have.

1. Entra admin center > **Entra ID** > **Authentication methods** > **Authentication strengths** > **New authentication strength**.
2. **Name**: `Passkey setup`.
3. Check **Windows Hello For Business / Platform Credential**, **Passkeys (FIDO2)**, and **Temporary Access Pass (Multi-use)**.
4. Select **Next** > **Create**.

## 2.2 Create the eight Conditional Access policies, all Off

Create each policy below the same way:

1. Entra admin center > **Entra ID** > **Conditional Access** > **Policies** > **New policy**.
2. **Name**: the name in the table.
3. **Users** > **Include**: as in the table. **Exclude** > **Users and groups** > `Emergency admins`. Every policy excludes `Emergency admins`.
4. **Target resources**, **Conditions**, **Grant**, and **Session**: as in the table. Anything the table does not list stays as it is.
5. **Enable policy**: **Off**. Select **Create**.

| Name | Users > Include | Target resources | Conditions | Access controls |
|------|-----------------|------------------|------------|-----------------|
| CA01 Block legacy sign-in | **All users** | **All resources** | **Client apps**: Configure Yes. Check only **Exchange ActiveSync clients** and **Other clients** | **Grant**: **Block access** |
| CA02 Block device code flow | **All users** | **All resources** | **Authentication flows**: Configure Yes. Check **Device code flow** | **Grant**: **Block access** |
| CA03 Passkey for every sign-in | **All users** | **All resources** | None | **Grant**: **Require authentication strength** > **Phishing-resistant MFA** |
| CA04 Passkey for admin roles | **Directory roles**: the 18 roles listed below | **All resources** | None | **Grant**: **Require authentication strength** > **Phishing-resistant MFA** |
| CA05 Passkey for Azure management | **All users** | **Select resources** > **Windows Azure Service Management API** | None | **Grant**: **Require authentication strength** > **Phishing-resistant MFA** |
| CA06 Passkey setup with Temporary Access Pass | **All users** | **User actions** > **Register security information** | None | **Grant**: **Require authentication strength** > `Passkey setup` |
| CA07 CMMC compliant computer only | **Select users and groups** > `CMMC` | **All resources** | None | **Grant**: **Require device to be marked as compliant** |
| CA08 CMMC sign in every 12 hours | **Select users and groups** > `CMMC` | **All resources** | None | **Session**: **Sign-in frequency** > **Periodic reauthentication** > 12 Hours. **Persistent browser session** > **Never persistent** |

The 18 directory roles for CA04: Global Administrator, Application Administrator, Authentication Administrator, Authentication Policy Administrator, Billing Administrator, Cloud Application Administrator, Compliance Administrator, Conditional Access Administrator, Exchange Administrator, Helpdesk Administrator, Identity Governance Administrator, Intune Administrator, Password Administrator, Privileged Authentication Administrator, Privileged Role Administrator, Security Administrator, SharePoint Administrator, User Administrator.

Verify: **Policies** lists CA01 to CA08, and every one shows **Off**.

## 2.3 Every employee registers a passkey (Security Defaults is still on)

Do this before the switch-over night, so nobody needs a Temporary Access Pass on the night. Security Defaults is still on, so every employee already signs in with a password and a Microsoft Authenticator approval. Use that sign-in.

Every employee needs a phone that runs iOS 17 or later, or Android 14 or later. An employee whose phone is older gets a FIDO2 security key instead, registered the same way at step 4.

1. Employee: install **Microsoft Authenticator** on the phone from the App Store or Google Play. If the app asks you to sign in, do it.
2. Employee: on a computer, go to https://mysignins.microsoft.com/security-info and sign in with your password and the Microsoft Authenticator approval.
3. Employee: **Add sign-in method** > **Passkey**.
4. Employee: choose **Microsoft Authenticator** (or **Security key** if you were given one) and follow the prompts.
5. Verify: your **Security info** page lists a passkey.
6. Admin: write the employee's name on your Passkey list.

## 2.4 Test every passkey before the switch-over night

The test proves the passkey works. Do not skip it.

1. Employee: open a new private browser window and go to https://myaccount.microsoft.com.
2. Enter your work email. Select **Sign-in options** > **Face, fingerprint, PIN, or security key**. Approve on your phone, or touch your security key.
3. Verify: the page shows your account.
4. Admin: tick the employee's name on your Passkey list.

Do not go on until every employee is ticked.

## 2.5 The switch-over night

Do steps 1 to 4 after work hours, when no employee is signing in. Ask employees not to sign in to anything until you say you are done.

Before you start, open CA03, CA01, CA02, CA04, CA05, CA06, and CA08 each in its own browser tab. In each tab, set **Enable policy** to **On**, and do not select **Save** yet.

1. Entra admin center > **Entra ID** > **Overview** > **Properties** > **Manage security defaults**. **Security defaults**: **Disabled**. Reason: **My organization is using Conditional Access**. Select **Save**.
2. Right away, in the CA03 tab, select **Save**.
3. Then select **Save** in the CA01, CA02, CA06, CA04, CA05, and CA08 tabs.
4. Leave CA07 **Off**. Part 6 turns it on after every Windows computer is compliant.
5. Verify: sign in as a regular employee in a new private browser window at https://myaccount.microsoft.com. The sign-in asks for a passkey. A password alone does not get in.

**The one gap, stated plainly.** Between step 1 and step 2, about one minute, a new sign-in to Microsoft 365 needs only a password. Employees who are already signed in are not affected, and employees are asked not to sign in that night. Microsoft documents no way to turn on a Conditional Access policy while Security Defaults is on, and Microsoft documents no report-only mode for that case, so this gap cannot be removed. This order makes it as short as it can be.

## 2.6 Turn off every sign-in method that is not a passkey

Passkeys in Microsoft Authenticator are controlled by the **Passkey (FIDO2)** method, not by the **Microsoft Authenticator** method. Microsoft's passkey requirements name only the **Passkey (FIDO2)** method. Turning off **Microsoft Authenticator** turns off push approvals and phone sign-in. It does not turn off the passkey in the app.

1. Entra admin center > **Entra ID** > **Authentication methods** > **Policies**.
2. Open each method below, set **Enable** to Off, and select **Save**.

| Method | Setting |
|--------|---------|
| Passkey (FIDO2) | On (from Part 1) |
| Temporary Access Pass | On (from Part 1) |
| Microsoft Authenticator | Off |
| SMS | Off |
| Voice call | Off |
| Third-party software OATH tokens | Off |
| Hardware OATH tokens | Off |
| Email OTP | Off |
| Certificate-based authentication | Off |

3. On the same page, select **Manage migration** > **Migration Complete** > **Save**. This makes the old multifactor settings page stop applying.
4. Verify: repeat the step 2.4 test with one employee. The passkey on the phone still signs in, and the sign-in does not offer a phone approval.

## 2.7 A new employee

1. Admin: create the account and assign Business Premium (step 1.1).
2. Admin: Entra admin center > **Entra ID** > **Users** > select the employee > **Authentication methods** > **Add authentication method** > **Temporary Access Pass** > **Add**. Give the pass to the employee in person or by phone call. Never by email.
3. Employee: install **Microsoft Authenticator**. Go to https://mysignins.microsoft.com/security-info and sign in with the pass. This is the only place CA06 accepts a Temporary Access Pass.
4. Employee: **Add sign-in method** > **Passkey** and follow the prompts.
5. Admin: run the step 2.4 test with the employee.
6. Admin: if the employee will handle CUI, add the employee to the `CMMC` group, then set up the Windows computer (step 3.3).

Add a new employee to the `CMMC` group only after the passkey is registered. After CA07 is on, a member of `CMMC` can open the Security info page only from a compliant Windows computer.

## 2.8 An employee loses a phone

1. Admin: issue a Temporary Access Pass (step 2.7, step 2).
2. Employee: register a passkey on the new phone (step 2.7, steps 3 and 4).
3. Admin: Entra admin center > **Entra ID** > **Users** > select the employee > **Authentication methods** > delete the passkey for the lost phone.

## 2.9 Accounts

1. One named account per person. Nobody shares an account.
2. Each admin role is given to a named person's account. The emergency admin accounts are used only in an emergency.
