# 2. Identity and access

Entra admin center → Entra ID → Conditional Access.

Create the five policies below. Include the `CUI users` group. Include the directory roles that can change the tenant. Exclude the break-glass account from every policy. Start each policy in report-only. Read a few days of sign-in logs. Then set the state to On, in the order below. The compliant-device policy is last.

Every user and every administrator these policies include needs Entra ID P1. A user without that service plan is not covered.

All five target all cloud apps.

| Order | Name | Configuration | Enable when |
|-------|------|-----------------|-------------|
| 1 | Require multifactor authentication | Users: `CUI users`, and the administrator directory roles. Grant: require multifactor authentication. | Each of those people has registered Microsoft Authenticator or a passkey. |
| 2 | Block legacy authentication | Client apps: Exchange ActiveSync and other clients. Grant: block. | Mail clients are on modern authentication. |
| 3 | Block unsupported device platforms | Conditions: include the device platforms you do not manage. Exclude Windows. Grant: block. | Managed laptops are Windows. |
| 4 | No persistent browser session | Session: persistent browser session set to never persistent. | Report-only results are clean. |
| 5 | Require compliant device | Grant: require device to be marked compliant. | Those devices show compliant in Intune. |

On policy 3, leave Windows out of the platforms you block. A policy that excludes every platform, including Windows, never matches.

## Registration

Register Microsoft Authenticator for each person in `CUI users`, and for each administrator, before you hand over a laptop. The first sign-in otherwise stops on enrollment. The password is accepted, and the second step is the registration interrupt. One completed app notification finishes it.

Do not turn Security Defaults back on to force that prompt.

## Accounts that go quiet

Define the inactivity period as 90 days.

Every 90 days, review the interactive sign-in log for each member of `CUI users` and each account that holds a directory role. Disable an account that has no successful interactive sign-in in those 90 days.

Do not disable the break-glass account for inactivity. It is supposed to sit unused. Investigate any sign-in it does make.

Keep a record of the review: the date, the person who ran it, and the accounts that were disabled.
