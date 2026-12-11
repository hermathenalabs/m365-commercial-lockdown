# 4. CUI containment

CUI is stored in the collaboration product the organization already uses. These settings stop Word, Excel, PowerPoint, and OneDrive from copying it into Microsoft 365.

SharePoint, OneDrive, and Exchange are for work that is not CUI. Do not put CUI there.

## Block Known Folder Move

Settings catalog. Assign to `Company devices`. The setting is device scope.

| Setting | Value |
|---------|--------|
| Prevent users from moving their Windows known folders to OneDrive | Enabled |

Documents and Desktop stay on the local disk.

## Office cloud save

Settings catalog. Assign to `CUI users`. These settings are user scope. They follow the user.

| Setting | Value |
|---------|--------|
| Show OneDrive Sign In | Disabled |
| Turn off AutoSave by default in Word | Enabled |
| Turn off AutoSave by default in Excel | Enabled |
| Turn off AutoSave by default in PowerPoint | Enabled |
| Disable user from setting personal site as default location | Enabled |

Read the value, not the friendliness of the label. Show OneDrive Sign In is Disabled. Turn off AutoSave by default is Enabled.

Each AutoSave setting has a required child, the AutoSave default, set to AutoSave Is Off By Default. Word, Excel, and PowerPoint each need that child. Saving the parent without the child fails.

## What you do not get from a policy

There is no settings-catalog switch that uninstalls the OneDrive sync client. Removing the client is an application assignment.

Save As to a local folder still works. The file goes back into the collaboration product when the work is done. That is the handling rule.
