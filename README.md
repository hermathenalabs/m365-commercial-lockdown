# Microsoft 365 Commercial Lockdown Series

NIST SP 800-171 Rev 2 and CMMC Level 2. This guide is a checklist. Do the parts in order. Each step tells you what to click, what to set, and how to check that it worked.

Microsoft changes its menus often, so some names and paths may differ from what you see.

## License and Terms of Use

Copyright 2026 Hermathena Labs LLC. Licensed under [Creative Commons Attribution-NonCommercial-NoDerivatives 4.0 International (CC BY-NC-ND 4.0)](https://creativecommons.org/licenses/by-nc-nd/4.0/), the full legal text in [LICENSE](LICENSE), together with the Hermathena Labs LLC License Clarification and Internal-Use Grant in **[TERMS-OF-USE.md](TERMS-OF-USE.md)**. Read [TERMS-OF-USE.md](TERMS-OF-USE.md) before using this guide.

**Free for your own tenant.** Any organization, including a for-profit defense contractor, may copy, use, and adapt this guide for its own internal use to harden its own Microsoft 365 tenant at no cost.

> ### Note to MSPs, Consultants, and Service Providers
>
> This guide is free for the defense companies that use it on their own tenants. It is not free material for paid services.
>
> **You may:**
>
> - Use it to harden your own company's Microsoft 365 tenant.
> - Send a client the link to this repository so the client can use it on its own tenant.
> - Open issues to report Microsoft UI drift, errors, or questions.
>
> **You may not, without a written commercial license from Hermathena Labs LLC:**
>
> - Use it to deliver paid client work, including implementation, hardening, remediation, managed services, assessments, or training.
> - Copy, package, white-label, rebrand, or resell it, in whole or in part, in your own deliverables, playbooks, templates, or products.
> - Remove or hide the Hermathena Labs attribution or this notice.
>
> For a commercial license, email [info@hermathenalabs.com](mailto:info@hermathenalabs.com).

## Process CUI without migrating to GCC High

**You can process CUI on Windows endpoints managed by Microsoft 365 Commercial**, as long as CUI never enters Microsoft 365 Commercial cloud services.

This guide locks down a commercial Microsoft 365 tenant and its managed Windows endpoints so you can bring those machines into scope for a **NIST SP 800-171 Rev 2 / CMMC Level 2** assessment, without migrating your entire organization to GCC or GCC High. Skip the cost, licensing jump, and disruption of a full government-cloud migration. Harden the specific Windows endpoints that handle CUI and keep the rest of your business moving.

> **Hard boundary: do not process, store, or transmit CUI inside Microsoft 365 Commercial cloud services** (Exchange Online email, SharePoint, OneDrive, Teams, or Office cloud services). Microsoft states this plainly in its [Public Sector Blog](https://techcommunity.microsoft.com/blog/publicsectorblog/understanding-compliance-between-commercial-government-dod--secret-offerings---m/4225436): *"Microsoft does not recommend it. Why? We did not create Microsoft 365 Commercial to support the management of CUI."* Its [NIST SP 800-171 compliance documentation](https://learn.microsoft.com/en-us/compliance/regulatory/offering-nist-sp-800-171) adds: *"Note that Office 365 Commercial isn't included in the third-party audit conducted for NIST 800-171 and isn't in scope."* Keep CUI out of those cloud services; this guide hardens the tenant and the Windows endpoints where your team actually works.

### CMMC Level 1

For Microsoft 365 identity and managed Windows endpoints, this baseline goes beyond the technical practices required for CMMC Level 1 (FAR 52.204-21). It does not satisfy Level 1 by itself, because Level 1 also requires practices outside Microsoft 365: physical protection (`3.10.1`, `3.10.3`, `3.10.4`, `3.10.5`), media sanitization and disposal (`3.8.3`), controlling publicly accessible content (`3.1.22`), and network perimeter/subnetwork separation (`3.13.1`, `3.13.5`).

## The rule that makes this work

**CUI never goes into Microsoft 365.** CUI lives only in your CUI enclave. Microsoft 365 is where your people sign in, and Intune is how you lock down the Windows computers they use to reach the CUI enclave. This guide locks down those sign-ins and those Windows computers. It does not build the CUI enclave.

## Words this guide uses

Each word below means one thing, every time it appears.

| Word | What it means |
|------|---------------|
| CUI enclave | The separate, locked-down system outside Microsoft 365 where your company stores, opens, and shares CUI. This guide does not build it. |
| Microsoft 365 | Your company's regular Microsoft 365 subscription. Not GCC High. |
| employee | Anyone who signs in to your company's Microsoft 365. |
| `CMMC` group | The security group of employees who handle CUI. The CUI-only rules in this guide apply only to this group. |
| Windows computer | A Windows 11 Pro computer owned by the company. The Windows settings in Parts 3, 4, and 5 apply to the Windows computers used by the `CMMC` group. |
| personal computer | Any computer or phone that is not a compliant Windows computer, such as a home PC. |
| admin | An employee who holds an admin role in Microsoft 365. |
| emergency admin account | One of two spare Global Administrator accounts kept for the day every other admin is locked out. They sit in the `Emergency admins` group. |
| passkey | A sign-in that cannot be phished: a passkey stored in the Microsoft Authenticator app on a phone, a passkey on a FIDO2 security key, or Windows Hello for Business on a Windows computer. |
| Temporary Access Pass | A short-lived pass that an admin creates so an employee can register a passkey. It is never used to sign in to anything else. |
| Conditional Access policy | A sign-in rule in the Entra admin center. This guide creates eight, named CA01 to CA08. |
| compliant | Intune's mark on a Windows computer that passes the compliance policy in Part 6. |
| Microsoft 365 admin center | https://admin.microsoft.com |
| Entra admin center | https://entra.microsoft.com |
| Intune admin center | https://intune.microsoft.com |
| Defender portal | https://security.microsoft.com |
| Azure portal | https://portal.azure.com |

Text in **bold** inside a step is the exact label you see on the Microsoft screen.

## What you buy

| Item | What to buy | How it is billed |
|------|-------------|------------------|
| License | Microsoft 365 Business Premium for every employee. | Per employee, each month. |
| Security keys | Two FIDO2 security keys, one for each emergency admin account. | One-time purchase. |
| Log storage | An Azure subscription for Microsoft Sentinel (Part 5). | By the amount of log data stored, each month. |

Business Premium includes everything else this guide uses: Conditional Access, Intune, and Defender. These three items are the only costs, plus one more FIDO2 security key for any employee whose phone is too old for passkeys (see below).

## What each employee needs

A phone with Microsoft Authenticator installed. The phone runs iOS 17 or later, or Android 14 or later. Microsoft requires these versions for passkeys in Microsoft Authenticator. An employee whose phone is older gets a FIDO2 security key instead.

## The parts

| Done | Part | Guide | What you do |
|------|------|-------|-------------|
| [ ] | 1 | [Foundation](01-foundation.md) | Licenses, the two groups, passkeys and Temporary Access Pass turned on, two emergency admin accounts. |
| [ ] | 2 | [Sign-in](02-identity-access.md) | Every employee registers a passkey. Eight Conditional Access policies. Security Defaults off. Weak sign-in methods off. |
| [ ] | 3 | [Windows computers](03-endpoint.md) | Set up each Windows computer, enroll it in Intune, and apply the Windows settings. |
| [ ] | 4 | [CUI containment](04-cui-containment.md) | Stop Word, Excel, PowerPoint, and OneDrive from saving files into Microsoft's cloud. |
| [ ] | 5 | [Defender and monitoring](05-defender-monitoring.md) | Antivirus, attack surface reduction, firewall, and Sentinel alerts. |
| [ ] | 6 | [Compliance and Windows Hello](06-compliance-and-hello.md) | Windows Hello for Business, the compliance policy, and the rule that only a compliant Windows computer reaches Microsoft 365. |
| [ ] | 7 | [Validation](07-validation.md) | The checks that prove the build works. |

[Control mapping](control-mapping.md) lists the NIST SP 800-171 Rev 2 requirements this guide meets, the step that meets each one, and the one requirement it only partly meets. A requirement that is not in that table is outside this guide.

## Deploy scripts

The [deploy scripts](iac/README.md) create these Intune policies and Sentinel rules with code. Read [iac/README.md](iac/README.md) before you run them.

## What applies to whom

| Rule | Who it covers |
|------|---------------|
| Business Premium, passkey for every sign-in, legacy sign-in blocked, device code flow blocked, Intune enrollment, Windows Hello for Business | Every employee |
| Only a compliant Windows computer can sign in, sign in again every 12 hours, Windows settings, CUI containment | The `CMMC` group |

## What this guide does not cover

The CUI enclave's own controls: storing, backing up, sending, and encrypting CUI inside the CUI enclave. Physical security, people screening, training, and incident response plans. Your written System Security Plan.

### Sending and receiving CUI

Because CUI stays on your hardened endpoints and out of Microsoft 365 Commercial cloud services, you choose how your organization sends and receives CUI:

- **Portal-only workflows (such as DoD SAFE):** If you only download or submit CUI through a prime contractor or government portal like DoD SAFE, the hardened Windows endpoint handles that on its own. No separate file-sharing system required.
- **Ongoing CUI storage and sharing:** If your team stores, collaborates on, or exchanges CUI regularly, pair these hardened endpoints with a separate CUI-capable file-sharing system outside Microsoft 365 Commercial.

**Hermathena Vault** is one turnkey option for CUI storage and file sharing alongside this baseline. There are other options as well. Contact us at [info@hermathenalabs.com](mailto:info@hermathenalabs.com) or [hermathenalabs.com](https://hermathenalabs.com) to walk through what fits your scope.

## Feedback and Issues

Found a Microsoft portal change, a renamed setting, or an error? Report it with a GitHub Issue or Discussion. This repository does not accept pull requests. See [CONTRIBUTING.md](CONTRIBUTING.md). To report a security issue or errata privately, see [SECURITY.md](SECURITY.md).

## About

Published by [Hermathena Labs LLC](https://hermathenalabs.com). Questions and corrections: [info@hermathenalabs.com](mailto:info@hermathenalabs.com).
