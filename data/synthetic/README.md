# Synthetic data

> **Everything in this folder, and everything the demo seeder creates, is SYNTHETIC.**
> No record describes a real person, phone number, account, balance or transaction.
> CreditBridge was never run on real users' data: the planned pilot did not take place.

## What's here

| File | Purpose |
|---|---|
| `sms-fixtures.json` | Invented mobile-money SMS messages for EcoCash, CABS, OneMoney, InnBucks and Telecash, plus the expected parse result. Used by `mobile/test/sms_parser_test.dart`. The formats follow the parser's patterns and may not match every real provider message. |

## Demo personas (created by the API at startup)

When the API starts with `SEED_DEMO=true`, `api/CreditBridge.Api/Data/StartupSeeder.cs` deterministically generates 90 days of transactions (14 for the thin file) for five behavioural personas, plus a demo lender:

| Username | Persona | Behaviour | Consent to demo lender | Score (example run, 30 Nov 2026) |
|---|---|---|---|---|
| `demo.steady` | Steady Trader | Regular takings every ~3 days, modest spending | Yes | 710 |
| `demo.gig` | Gig Worker | Irregular income (≈45% of paydays missed) | Yes | 301 |
| `demo.overdraft` | Overdraft-Prone | Spends to near zero, small weekly bets | Yes | 220 |
| `demo.saver` | Monthly Saver | One monthly income, low spending | Yes | 723 |
| `demo.thinfile` | Thin File | Only two weeks of history | **No** (lender inquiry returns 403) | 497 |
| `demo.lender` | Lender officer | Works for "Demo Microfinance (synthetic)" | – | – |

The transaction history is generated relative to the current date, so scores can move by a few points between runs.

All demo accounts share the password set in `DEMO_PASSWORD` (default `demo-password-123`). Phone numbers are `000000xxxx`, which is deliberately not valid, and emails use the reserved `example.org` domain.

Note: the thin-file persona scores mid-range (≈500) with only two weeks of data. The formula does not yet penalise short histories; see [`docs/MODEL_CARD.md`](../../docs/MODEL_CARD.md).

Also: the demo transactions record merchant names but no receiver phone numbers, so "Unique receivers" shows 0 for every persona and the Account Activity factor rests on the weekend ratio alone.
