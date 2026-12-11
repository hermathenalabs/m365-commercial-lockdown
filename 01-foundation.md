# 1. Foundation

## License

Every user that a Conditional Access policy in Part 2 targets needs Entra ID P1. Every user who enrolls a Windows device needs Intune. Every enrolled device needs Defender for Business.

Microsoft 365 Business Premium includes Entra ID P1, Intune, and Defender for Business. Office 365 E5 does not. An Office 365 E5 user is not covered by Conditional Access and cannot enroll a device under this build until that user also has those three service plans.

Open the user's license details and confirm Intune and Defender show Success before you enroll that user's device.

Defender for Business is the antivirus in this guide. The settings stay inside Defender for Business. This build does not use Defender for Endpoint Plan 2.

## Groups

Create two groups.

**CUI users.** A security group, assigned membership, not mail-enabled, not role-assignable. Name it `CUI users`. Put a person in it when that person handles CUI. Do not put device objects in it. A policy assigned to this group applies to that user, and a device setting in the policy applies to the Windows device where that user is the primary user.

**Company devices.** A group of the Windows devices you enroll. The update ring, the firewall, antivirus, and the other device policies in Parts 3 and 5 target this group.

A person who is not in `CUI users` does not get the Office save lockdown.

## Break-glass account

Create one cloud-only account. Assign Global Administrator. Set a long random password and store it offline. Do not use it for daily mail or daily administration.

Sign in once and confirm it reaches the Entra admin center. Exclude this account from every Conditional Access policy in Part 2, before any of those policies leave report-only.

The daily administrator is a different account. That account is subject to every policy in Part 2.

## Security Defaults

Turn Security Defaults off.

Entra admin center → Identity → Overview → Properties → Manage security defaults → Disabled.

Security Defaults and Conditional Access cannot both enforce. Part 2 is the multifactor control, and it applies to every in-scope user.

## Before you enroll laptops

Finish Part 2 through report-only, with the break-glass exclusion in place, before you turn on the compliant-device policy. That policy blocks a user whose device is not enrolled and compliant.
