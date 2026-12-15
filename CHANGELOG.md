# Changelog

All notable changes to this guide are recorded here. Versions follow [Semantic Versioning](https://semver.org/). Fixes cite the issue number and credit the reporter.

## [2.0.0] - 2026-12-14

Rewritten in plain English for the lone IT person at a small defense company.

### Changed

- Passkeys are required for every sign-in through Conditional Access. Security Defaults is turned off.
- Weak sign-in methods are turned off. Only passkeys and the Temporary Access Pass stay on.
- Windows Hello for Business is on by default for every company Windows computer.
- The CUI-only rules apply only to the `CMMC` group: only a compliant Windows computer can sign in, sign in again every 12 hours, the Windows settings, and CUI containment.
- CUI never goes into Microsoft 365. CUI lives only in the CUI enclave.
- Chapter 6 is now Compliance and Windows Hello. The old chapter 6, External connections, is removed.
- Two emergency admin accounts with FIDO2 security keys are added.
- The control mapping is updated.

### Added

- The deployable scripts were added under `iac/`.

## [1.0.0] - 2026-12-11

Initial public release.

### Added

- Seven chapters: 1. Foundation, 2. Identity and access, 3. Endpoint, 4. CUI containment, 5. Defender and monitoring, 6. External connections, 7. Validation.
- Control mapping to NIST SP 800-171 Rev 2.
- PDF and DOCX editions attached to the v1.0.0 release.
- License: CC BY-NC-ND 4.0 ([LICENSE](LICENSE)), with the Hermathena Labs LLC License Clarification and Internal-Use Grant and the Note to MSPs, Consultants, and Service Providers in [TERMS-OF-USE.md](TERMS-OF-USE.md).

[1.0.0]: https://github.com/hermathenalabs/m365-commercial-lockdown/releases/tag/v1.0.0
[2.0.0]: https://github.com/hermathenalabs/m365-commercial-lockdown/releases/tag/v2.0.0
