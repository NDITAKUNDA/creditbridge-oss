# Security policy

CreditBridge is a research and portfolio proof of concept. It is **not** production software and should not hold real people's financial data.

## Reporting a vulnerability

Please report privately using GitHub's **[Report a vulnerability](https://github.com/NDITAKUNDA/creditbridge/security/advisories/new)** form (Security tab → Advisories). Don't open a public issue for security problems.

Include the affected endpoint or file, steps to reproduce, and the impact. You can expect an acknowledgement within a week. This is a one-person project, so fixes are best-effort.

Only the `main` branch is supported.

## Known limitations

These are known and accepted for a proof of concept. Fix them before any real deployment.

| Area | Limitation |
|---|---|
| Authentication | Login, signup and password-reset endpoints are rate-limited **per IP** (10 requests a minute by default; `RateLimiting__AuthPermitLimit`, `RateLimiting__AuthWindowSeconds`). There is no per-account lockout, so a distributed brute-force attack is still possible. Behind a reverse proxy, configure forwarded headers so the limiter sees client IPs. |
| Password reset | No email service. In `Development` the reset token is returned in the API response for local testing. In other environments it is only logged to the server console. |
| Data at rest | Personal data (names, phone numbers, ID-document paths) is not encrypted at the field level. |
| Audit log | Lender staff with `AuditLogs.View` can read the whole audit log, not only their own lender's entries. |
| Tokens | JWTs are valid for 8 hours (8 days with "remember me"). Revocation is in-memory and lost on restart. |
| Transport | The API serves plain HTTP. Put it behind TLS. The Android app allows cleartext traffic so it can reach a local API. |
| Uploads | Profile images and ID documents are stored on local disk (`uploads/`). There is no malware scanning. |

## Fixed before publication

These issues existed in the original capstone code and were fixed when it was prepared for open-sourcing:

- **Consent bypass:** any logged-in borrower or lender could read any user's score, PDF report, explanation, statistics and risk profile, and could inject mock transactions into another user's history. Record-level checks now apply (`Classes/AccessControl.cs`).
- **Lender impersonation:** credit inquiries trusted a caller-supplied `lenderId`.
- **Password-reset token** returned in every response.
- **MD5** password-hash fallback, and a seeded admin account with an unsalted MD5 hash.
- **Secrets** committed in `appsettings.json`.

## Secrets

Never commit `.env`. The API refuses to start outside `Development` if `JWT__Secret` is missing, shorter than 32 characters, or still a placeholder.
