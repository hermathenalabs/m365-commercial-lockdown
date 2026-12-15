# Part 1. Foundation

Do these steps in order. Do not turn anything off yet. Security Defaults stays as it is until Part 2.

## 1.1 Buy and assign Business Premium

1. Buy Microsoft 365 Business Premium for every employee.
2. Microsoft 365 admin center > **Billing** > **Licenses** > **Microsoft 365 Business Premium** > **Assign licenses**. Add every employee.
3. Verify: open any employee in **Users** > **Active users** > **Licenses and apps**. **Microsoft 365 Business Premium** is checked.

## 1.2 Create the `CMMC` group

1. Entra admin center > **Entra ID** > **Groups** > **All groups** > **New group**.
2. **Group type**: Security. **Group name**: `CMMC`. **Membership type**: Assigned.
3. Under **Members**, add every employee who handles CUI. Add people only. Do not add computers.
4. Select **Create**.

## 1.3 Create the `Emergency admins` group

1. Entra admin center > **Entra ID** > **Groups** > **All groups** > **New group**.
2. **Group type**: Security. **Group name**: `Emergency admins`. **Membership type**: Assigned.
3. Select **Create**. You add the two accounts in step 1.6.

## 1.4 Turn on passkeys

1. Entra admin center > **Entra ID** > **Authentication methods** > **Policies** > **Passkey (FIDO2)**.
2. Select the banner link to opt in to **passkey profiles**. Microsoft does not allow you to opt out later. If no banner shows, the company already opted in.
3. **Configure** tab: **Allow self-service set up**: **Yes**.
4. Select the **Default passkey profile**. **Passkey types**: **Device-bound**. Leave **Enforce attestation** and the key restriction settings as they are. Select **Save**.
5. **Enable and target** tab: **Enable** On. **Add target** > **All users**. Select the **Default passkey profile**. Select **Save**.

This one setting governs passkeys in Microsoft Authenticator and passkeys on FIDO2 security keys. Microsoft lists the Passkey (FIDO2) setting as the requirement for passkeys in Microsoft Authenticator.

## 1.5 Turn on Temporary Access Pass

1. Entra admin center > **Entra ID** > **Authentication methods** > **Policies** > **Temporary Access Pass**.
2. **Enable** On. **Target**: All users.
3. **Configure**: **Default lifetime**: 1 hour. **One-time use**: No. Leave every other setting as it is.
4. Select **Save**.

## 1.6 Create the two emergency admin accounts

Do this once for each of the two accounts.

1. Entra admin center > **Entra ID** > **Users** > **New user** > **Create new user**.
2. **User principal name**: `emergency-admin-1` (then `emergency-admin-2`) on your **.onmicrosoft.com** domain. Do not use your company's own email domain.
3. **Assignments** > **Add role** > **Global Administrator**. Select **Create**.
4. Open the new user > **Groups** > add it to `Emergency admins`.
5. Open the new user > **Authentication methods** > **Add authentication method** > **Temporary Access Pass** > **Add**. Copy the pass.
6. In a private browser window, go to https://mysignins.microsoft.com/security-info and sign in as the new account with the pass.
7. **Add sign-in method** > **Passkey** > **Security key**. Insert one of the two FIDO2 security keys and follow the prompts.
8. Verify: sign out, then sign in to the Entra admin center as the new account with the security key. You reach the admin center.
9. Store each security key in a separate locked place. Record where in your System Security Plan.

Emergency admin accounts get no Business Premium license and are never used for daily work.
