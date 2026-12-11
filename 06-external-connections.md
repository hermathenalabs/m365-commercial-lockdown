# 6. External connections

Entra admin center → External Identities → Cross-tenant access settings → Default settings.

An in-scope user reaches another Microsoft 365 tenant through these settings. Limit that path to the organizations that have a reason to be there.

| Setting | Value |
|---------|--------|
| B2B collaboration, outbound | Block all users and all applications |
| B2B direct connect, outbound | Block all users and all applications |
| B2B collaboration, inbound | Block all external users and all applications |
| B2B direct connect, inbound | Block |

For each outside tenant the organization has decided to work with, open Organizational settings → Add organization, and enter the tenant ID. On that organization, allow outbound B2B collaboration for the specific users who need it, and only the applications they need. Leave inbound blocked unless people from that organization must sign in to this tenant.

The other organization has to allow this tenant on their side. Until both sides allow the path, a signed-in join fails.

Do not leave the outbound default at Allow.
