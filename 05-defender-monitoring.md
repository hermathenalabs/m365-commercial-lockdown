# Part 5. Defender and monitoring

Assign every policy in this part to `CMMC`.

## 5.1 Connect Defender to Intune

1. Defender portal > **System** > **Settings** > **Endpoints** > **General** > **Advanced features** > **Microsoft Intune connection**: **On**. Select **Save preferences**.
2. Intune admin center > **Endpoint security** > **Microsoft Defender for Endpoint**. Verify: **Connection status** shows **Enabled**.

## 5.2 Onboard Windows computers to Defender

1. Intune admin center > **Endpoint security** > **Endpoint detection and response** > **Create Policy**.
2. **Platform**: **Windows**. **Profile**: **Endpoint detection and response**. **Name**: `Defender Onboarding`.
3. **Microsoft Defender for Endpoint client configuration package type**: **Auto from connector**.
4. **Assignments**: `CMMC`. Select **Create**.

Defender vulnerability management then scans each onboarded Windows computer. The update ring in Part 3 patches what it finds.

## 5.3 Antivirus

1. Intune admin center > **Endpoint security** > **Antivirus** > **Create Policy**.
2. **Platform**: **Windows**. **Profile**: **Microsoft Defender Antivirus**. **Name**: `Defender Antivirus`.

| Setting | Value |
|---------|-------|
| Allow Realtime Monitoring | Allowed |
| Allow Behavior Monitoring | Allowed |
| Allow Archive Scanning | Allowed |
| Allow Script Scanning | Allowed |
| Allow scanning of all downloaded files and attachments | Allowed |
| Allow Email Scanning | Allowed |
| Allow Full Scan Removable Drive Scanning | Allowed |
| Real Time Scan Direction | Monitor all files (bi-directional) |
| PUA Protection | PUA Protection on |
| Enable Network Protection | Enabled (block mode) |
| Cloud Block Level | High |
| Submit Samples Consent | Send safe samples automatically |
| Signature Update Interval | 4 |

3. **Assignments**: `CMMC`. Select **Create**.

Signature Update Interval is in hours. Network protection in block mode shows an Edge page that says your organization blocked a site. To allow a site, add a URL allow indicator in the Defender portal. Network protection stays in block mode.

## 5.4 Attack surface reduction

1. Intune admin center > **Endpoint security** > **Attack surface reduction** > **Create Policy**.
2. **Platform**: **Windows**. **Profile**: **Attack Surface Reduction Rules**. **Name**: `Attack Surface Reduction`.
3. Set every rule below to **Block**.

- Block abuse of exploited vulnerable signed drivers (Device)
- Block Adobe Reader from creating child processes
- Block all Office applications from creating child processes
- Block credential stealing from the Windows local security authority subsystem
- Block executable content from email client and webmail
- Block execution of potentially obfuscated scripts
- Block JavaScript or VBScript from launching downloaded executable content
- Block Office applications from creating executable content
- Block Office applications from injecting code into other processes
- Block Office communication application from creating child processes
- Block persistence through WMI event subscription
- Block process creations originating from PSExec and WMI commands
- Block untrusted and unsigned processes that run from USB
- Block Win32 API calls from Office macros
- Use advanced protection against ransomware

4. **Assignments**: `CMMC`. Select **Create**.

## 5.5 Firewall

1. Intune admin center > **Endpoint security** > **Firewall** > **Create Policy**.
2. **Platform**: **Windows**. **Profile**: **Windows Firewall**. **Name**: `Windows Firewall`.

| Setting | Value |
|---------|-------|
| Enable Domain Network Firewall | True |
| Enable Private Network Firewall | True |
| Enable Public Network Firewall | True |

3. **Assignments**: `CMMC`. Select **Create**.

## 5.6 Sentinel log storage

Microsoft Entra keeps sign-in logs for 30 days. Sentinel keeps them for a year and sends alerts.

1. Azure portal > **Log Analytics workspaces** > **Create**. **Name**: `cui-logs`. Pick the region closest to you. Select **Review + Create** > **Create**.
2. Azure portal > **Microsoft Sentinel** > **Create** > select `cui-logs` > **Add**.
3. In Sentinel, open **Content hub**, install the **Microsoft Entra ID** solution, then open **Data connectors** > **Microsoft Entra ID** > **Open connector page**. Check **Sign-In Logs**, **Non-Interactive User Sign-In Log**, and **Audit Logs**. Select **Apply Changes**.
4. Set log retention to 365 days: `cui-logs` > **Settings** > **Usage and estimated costs** > **Data Retention** > 365 days.

## 5.7 Sentinel alerts

Create each rule in Sentinel > **Analytics** > **Create** > **Scheduled query rule**. Run each every 1 hour over the last 1 hour, except where the table says otherwise. Create an incident for each alert.

| Rule name | Query | Runs |
|-----------|-------|------|
| `Emergency admin account signed in` | `SigninLogs \| where UserPrincipalName startswith "emergency-admin"` | Every 1 hour over the last 1 hour |
| `Sign-in logs stopped arriving` | `SigninLogs \| where TimeGenerated > ago(24h) \| summarize Count = count() \| where Count == 0` | Every 24 hours over the last 24 hours |

**Alert threshold** for both: **Is greater than** 0.

Review new incidents every business day. Keep a record of each review.
