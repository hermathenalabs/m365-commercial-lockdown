# Control mapping

The NIST SP 800-171 Rev 2 requirements this guide meets, and the step that meets each one. A requirement that is not in this table is outside this guide. Scope: sign-in to Microsoft 365 for every employee, and the Windows computers used by the `CMMC` group. The CUI enclave's own controls are outside this guide.

| Requirement | Met by |
|-------------|--------|
| 3.1.1 Limit access to authorized users and devices | One named account per person (2.9). Passkey on every sign-in (CA03). Legacy sign-in blocked (CA01). Only a compliant Windows computer reaches Microsoft 365 for the `CMMC` group (CA07, Part 6). |
| 3.1.8 Limit unsuccessful logon attempts | Windows: `Account Lockout`, threshold 3 (3.8). Cloud sign-in: Microsoft Entra smart lockout, which locks after 10 failed attempts by Microsoft default. |
| 3.1.9 Privacy and security notices | `Logon Banner` (3.6). |
| 3.1.10 Session lock | Interactive Logon Machine Inactivity Limit 600 seconds, and password required on wake (3.5). |
| 3.1.11 End a session after a set condition | Sign in again every 12 hours, browser sessions never kept (CA08). Idle Remote Desktop sessions end at 15 minutes (3.9). |
| 3.1.12 Monitor and control remote access | Every cloud sign-in passes CA01 to CA08 and is logged. Sign-in logs kept 365 days with alerts (5.6, 5.7). |
| 3.1.18 Control connection of mobile devices | Only a compliant Windows computer reaches Microsoft 365 for the `CMMC` group. Phones are blocked (CA07). |
| 3.1.20 Control connections to and use of external systems | Personal computers and phones cannot reach Microsoft 365 for the `CMMC` group (CA07). |
| 3.3.1 Create and keep audit records | `Audit Policy` (3.10). Microsoft Entra sign-in and audit logs kept 365 days in Sentinel (5.6). |
| 3.3.2 Trace actions to individual users | One named account per person (2.9). |
| 3.3.4 Alert when audit logging fails | Sentinel rule `Sign-in logs stopped arriving` (5.7). |
| 3.3.7 Authoritative time source | `Time Synchronization`, server `time.nist.gov` (3.11). |
| 3.4.2 Enforce security configuration settings | The policies in Parts 3, 4, 5, and 6, enforced at sign-in by the compliance check (CA07). |
| 3.5.2 Authenticate users and devices | Microsoft Entra sign-in with a passkey (CA03). Windows computers joined to Microsoft Entra ID and enrolled in Intune (3.3). |
| 3.5.3 Multifactor authentication | **Met.** Multifactor authentication (passkeys) is required by CA03, CA04 and CA05. |
| 3.5.4 Replay-resistant authentication | Passkeys and Windows Hello for Business are phishing-resistant and answer a fresh challenge on each sign-in (CA03, 6.1). |
| 3.5.7 Password complexity | Windows passwords: length 14 with complexity on (3.7). Cloud sign-in needs a passkey (CA03). |
| 3.5.8 Prohibit password reuse | Windows passwords: history 24 (3.7). |
| 3.5.9 Temporary passwords with an immediate change | A Temporary Access Pass works for one hour and is used only to register a passkey (1.5, CA06, 2.7). |
| 3.8.7 Control removable media | `Removable Media Control`, write and run blocked (3.12). |
| 3.11.2 Scan for vulnerabilities | Defender vulnerability management on every onboarded Windows computer (5.2). |
| 3.13.9 End network connections after inactivity | Idle Remote Desktop sessions end and idle file-sharing sessions pause at 15 minutes (3.9). |
| 3.13.11 FIPS-validated cryptography | **Partly met.** `FIPS Algorithm Policy` on each Windows computer (3.13). Microsoft validates named Windows releases only. The requirement is met for a computer only if its Windows release is on Microsoft's FIPS 140 validation list. You check this and write it in your System Security Plan (3.13). |
| 3.13.16 Protect CUI at rest | BitLocker XTS-AES 256 on each Windows computer, recovery key in Microsoft Entra ID (3.14). |
| 3.14.1 Fix flaws on time | One update ring, quality update deadline 7 days (3.15). |
| 3.14.2 Malicious code protection | `Defender Antivirus` (5.3) and `Attack Surface Reduction`, every rule Block (5.4). |
| 3.14.4 Update malicious code protection | Signature update every 4 hours (5.3). |
| 3.14.5 Scan systems and files | Real-time scanning of all files, downloads, archives, scripts, and removable drives (5.3). |
| 3.14.6 Monitor systems and traffic for attacks | Network protection in block mode (5.3), Windows Firewall on for every network type (5.5), Sentinel alerts (5.7). |
