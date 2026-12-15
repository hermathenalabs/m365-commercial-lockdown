# Part 4. CUI containment

CUI lives only in the CUI enclave. Microsoft email, OneDrive, SharePoint, and Teams are for work that is not CUI. These two policies stop Windows and Office from copying files into OneDrive by default. Create them the way Part 3, step 3.4 describes, and assign both to `CMMC`.

## 4.1 Block Known Folder Move

Policy name: `Block Known Folder Move`.

| Setting | Value |
|---------|-------|
| Prevent users from moving their Windows known folders to OneDrive | Enabled |

Documents and Desktop stay on the Windows computer's own disk, which BitLocker encrypts.

## 4.2 Office Cloud Save

Policy name: `Office Cloud Save`.

| Setting | Value |
|---------|-------|
| Show OneDrive Sign In (User) | Disabled |
| Turn off AutoSave by default in Word (User) | Enabled |
| Turn off AutoSave by default in Excel (User) | Enabled |
| Turn off AutoSave by default in PowerPoint (User) | Enabled |
| Disable user from setting personal site as default location (User) | Enabled |

Set the values exactly as shown. **Show OneDrive Sign In** is **Disabled**. **Turn off AutoSave by default** is **Enabled**.

Each AutoSave setting has a child setting. Set it to **AutoSave Is Off By Default** for Word, Excel, and PowerPoint. Intune does not save the policy without it.

## 4.3 The rule for people

Open and save CUI only inside the CUI enclave. A file that lands on the Windows computer's disk stays protected by BitLocker. Move it into the CUI enclave and delete the local copy the same day.
