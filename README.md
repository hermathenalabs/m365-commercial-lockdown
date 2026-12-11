# Microsoft 365 Commercial for NIST SP 800-171

A build order for a commercial Microsoft 365 tenant. Microsoft 365 is the identity plane and the managed Windows endpoint. CUI stays in the collaboration product the organization already uses. These settings keep SharePoint, OneDrive, Exchange, and the PC from becoming a second copy of it.

Do the parts in order. Each one assumes the one before it.

## Process CUI without migrating to GCC High

**You can process CUI on Windows endpoints managed by Microsoft 365 Commercial**, as long as CUI never enters Microsoft 365 Commercial cloud services.

This guide locks down a commercial Microsoft 365 tenant and its managed Windows endpoints so you can bring those machines into scope for a **NIST SP 800-171 Rev 2 / CMMC Level 2** assessment, without migrating your entire organization to GCC or GCC High. Skip the cost, licensing jump, and disruption of a full government-cloud migration. Harden the specific Windows endpoints that handle CUI and keep the rest of your business moving.

> **Hard boundary: do not process, store, or transmit CUI inside Microsoft 365 Commercial cloud services** (Exchange Online email, SharePoint, OneDrive, Teams, or Office cloud services). Microsoft states this plainly in its [Public Sector Blog](https://techcommunity.microsoft.com/blog/publicsectorblog/understanding-compliance-between-commercial-government-dod--secret-offerings---m/4225436): *"Microsoft does not recommend it. Why? We did not create Microsoft 365 Commercial to support the management of CUI."* Its [NIST SP 800-171 compliance documentation](https://learn.microsoft.com/en-us/compliance/regulatory/offering-nist-sp-800-171) adds: *"Note that Office 365 Commercial isn't included in the third-party audit conducted for NIST 800-171 and isn't in scope."* Keep CUI out of those cloud services; this guide hardens the tenant and the Windows endpoints where your team actually works.

### CMMC Level 1

For Microsoft 365 identity and managed Windows endpoints, this baseline goes beyond the technical practices required for CMMC Level 1 (FAR 52.204-21). It does not satisfy Level 1 by itself, because Level 1 also requires practices outside Microsoft 365: physical protection (`3.10.1`, `3.10.3`, `3.10.4`, `3.10.5`), media sanitization and disposal (`3.8.3`), controlling publicly accessible content (`3.1.22`), and network perimeter/subnetwork separation (`3.13.1`, `3.13.5`).

### Sending and receiving CUI

Because CUI stays on your hardened endpoints and out of Microsoft 365 Commercial cloud services, you choose how your organization sends and receives CUI:

- **Portal-only workflows (such as DoD SAFE):** If you only download or submit CUI through a prime contractor or government portal like DoD SAFE, the hardened Windows endpoint handles that on its own. No separate file-sharing system required.
- **Ongoing CUI storage and sharing:** If your team stores, collaborates on, or exchanges CUI regularly, pair these hardened endpoints with a separate CUI-capable file-sharing system outside Microsoft 365 Commercial.

**Hermathena Vault** is one turnkey option for CUI storage and file sharing alongside this baseline. There are other options as well. Contact us at [info@hermathenalabs.com](mailto:info@hermathenalabs.com) or [hermathenalabs.com](https://hermathenalabs.com) to walk through what fits your scope.

| Part | Guide | What you build |
|------|-------|----------------|
| 1 | [Foundation](01-foundation.md) | License, the two groups, break-glass, Security Defaults off |
| 2 | [Identity and access](02-identity-access.md) | Conditional Access, and disabling accounts that go quiet |
| 3 | [Endpoint](03-endpoint.md) | Intune enrollment and the Windows policies |
| 4 | [CUI containment](04-cui-containment.md) | OneDrive and Office save paths closed |
| 5 | [Defender and monitoring](05-defender-monitoring.md) | Antivirus, attack surface reduction, Sentinel |
| 6 | [External connections](06-external-connections.md) | Which other tenants this tenant may sign in to |
| 7 | [Validation](07-validation.md) | The checks that show the build took |

[Control mapping](control-mapping.md) lists the NIST SP 800-171 Rev 2 practices these settings implement. A practice that is not in that table is outside this guide. Backup of CUI, transmission of CUI, and CUI at rest inside the collaboration product are that product's controls.

## What you need

| Item | Requirement |
|------|-------------|
| License | Entra ID P1, Intune, and Defender for Business on every user these policies target. Microsoft 365 Business Premium includes all three. Office 365 E5 includes none of them. |
| Tenant | A commercial workforce tenant. This guide is not GCC, GCC High, or DoD. |
| CUI store | The collaboration product the organization already chose. This guide does not install one. |
| Admins | One day-to-day Global Administrator, and one cloud-only break-glass Global Administrator excluded from every Conditional Access policy. |
| Groups | One security group for the people who handle CUI. One group for the company Windows devices. |

## Two choices

Security Defaults stay off. Multifactor authentication is a Conditional Access policy, and it covers every in-scope user, not only administrators. Turning Security Defaults on disables Conditional Access.

Defender network protection is Block. A site that must be reachable is an allow indicator. The feature stays on.

## Downloads

Each release attaches the full guide as a PDF and an editable DOCX, with `SHA256SUMS.txt` to verify them. Get them from the [latest release](https://github.com/hermathenalabs/m365-commercial-lockdown/releases/latest) or [v1.0.0](https://github.com/hermathenalabs/m365-commercial-lockdown/releases/tag/v1.0.0):

- [Hermathena_M365_Commercial_Lockdown_Series_v1.0.0.pdf](https://github.com/hermathenalabs/m365-commercial-lockdown/releases/download/v1.0.0/Hermathena_M365_Commercial_Lockdown_Series_v1.0.0.pdf)
- [Hermathena_M365_Commercial_Lockdown_Series_v1.0.0.docx](https://github.com/hermathenalabs/m365-commercial-lockdown/releases/download/v1.0.0/Hermathena_M365_Commercial_Lockdown_Series_v1.0.0.docx)
- [SHA256SUMS.txt](https://github.com/hermathenalabs/m365-commercial-lockdown/releases/download/v1.0.0/SHA256SUMS.txt)

See [CHANGELOG.md](CHANGELOG.md) for what changed.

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

## Feedback and Issues

Found a Microsoft portal change, a renamed setting, or an error? Report it with a GitHub Issue or Discussion. This repository does not accept pull requests. See [CONTRIBUTING.md](CONTRIBUTING.md). To report a security issue or errata privately, see [SECURITY.md](SECURITY.md).

## About

Published by [Hermathena Labs LLC](https://hermathenalabs.com). Questions: [info@hermathenalabs.com](mailto:info@hermathenalabs.com).
