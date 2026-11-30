# CreditBridge

**Explainable, consent-based credit scoring from mobile-money data, built for Zimbabwe's unbanked.**

[![CI](https://github.com/NDITAKUNDA/creditbridge/actions/workflows/ci.yml/badge.svg)](https://github.com/NDITAKUNDA/creditbridge/actions/workflows/ci.yml)
[![Code: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-lightgrey.svg)](LICENSE-docs)

In Zimbabwe, as across much of Africa, millions of economically active people are invisible to traditional credit scoring: informal traders, gig workers and small farmers. Their financial lives run through mobile money such as EcoCash, not bank accounts. CreditBridge explores whether that transaction history can produce a **fair, transparent and consent-based** credit signal.

It has three parts:
- an **Android app** that reads mobile-money SMS on the phone;
- an **ASP.NET Core API** that turns transactions into a 0–1000 score from six documented factors, explains each one in plain English, and cross-checks it with an ML.NET model;
- an **Angular dashboard** where a lender can see a score only if the borrower has granted time-limited consent, with every lookup audit-logged.

> ⚠️ **Proof of concept.** CreditBridge runs entirely on **synthetic data** and has **not** been validated against real repayment outcomes. It is a research and portfolio project, not a lending product. See the [model card](docs/MODEL_CARD.md).
>
> Built as my BSc Computer Science capstone at the University of Zimbabwe (2026, graded with a distinction).

```mermaid
flowchart LR
    SMS["Mobile-money SMS"] --> App["Flutter app<br/>(borrower)"]
    App -- REST + JWT --> API["ASP.NET Core API<br/>features · score · explanations<br/>consent · audit · ML cross-check"]
    Web["Angular dashboard<br/>(admin · lender)"] -- REST + JWT --> API
    API --> DB[("MySQL")]
```

## Screenshots

All data shown is synthetic demo data.

| A steady trader scores 710 ("Very Good"); the ML cross-check agrees | An overdraft-prone persona scores 220 ("Poor"); the ML model is 96 points off, and the page says so |
|---|---|
| ![Credit score page for the Steady Trader persona: score 710 with six weighted factors](docs/images/credit-score.png) | ![Credit score page for the Overdraft-Prone persona: score 220, with near-zero balances and gambling lowering the risk factor](docs/images/credit-score-overdraft.png) |
| **Every lender inquiry is audit-logged** | **Borrowers control consent per lender, with expiry and revoke** |
| ![Audit log showing three CreditInquiry entries by the demo lender](docs/images/audit-log.png) | ![Borrower's consent page showing active Credit Score Access consent to Demo Microfinance](docs/images/borrower-consent.png) |

<details>
<summary>More screenshots</summary>

| Score insights | Borrower's transactions | Member directory (admin) |
|---|---|---|
| ![Score insights: current score, percentile, strongest and weakest factor, improvement tip](docs/images/score-insights.png) | ![Transaction list for a demo borrower: income, bills, airtime and merchant payments](docs/images/borrower-transactions.png) | ![Admin member directory listing the six synthetic demo accounts](docs/images/admin-overview.png) |

</details>

The Android app isn't shown here; screenshots from an emulator are still to be added.

## Quick start (Docker)

Requires [Docker Desktop](https://www.docker.com/products/docker-desktop/).

```bash
git clone https://github.com/NDITAKUNDA/creditbridge.git
cd creditbridge
cp .env.example .env      # then replace every CHANGE_ME value (see the comments in the file)
docker compose up --build
```

Then open **http://localhost:8080**. On first start the API creates the database, applies migrations and seeds synthetic demo data. This takes about a minute.

| Sign in as | Username | Password |
|---|---|---|
| Administrator | `sysadmin` | your `ADMIN_SEED_PASSWORD` |
| Lender officer | `demo.lender` | `demo-password-123` |
| Borrowers | `demo.steady`, `demo.gig`, `demo.overdraft`, `demo.saver`, `demo.thinfile` | `demo-password-123` |

**See consent enforcement through the API** (on a fresh database the demo lender is `lenderId=1`, and the borrowers are users 3–7):

```bash
TOKEN=$(curl -s -X POST localhost:5017/auth/login -H 'Content-Type: application/json' \
  -d '{"UserName":"demo.lender","Password":"demo-password-123","RememberMe":false}' | jq -r .Token)

curl -X POST "localhost:5017/lenders/inquire/3?lenderId=1" -H "Authorization: Bearer $TOKEN"   # demo.steady consented → 200, score + factors, audit-logged
curl -X POST "localhost:5017/lenders/inquire/7?lenderId=1" -H "Authorization: Bearer $TOKEN"   # demo.thinfile did not  → 403
curl localhost:5017/credit-scores/model-info -H "Authorization: Bearer $TOKEN"                 # ML cross-check metrics
```

In the dashboard, sign in as `sysadmin` and open **Credit Scores → My Score** to browse every persona's score, factors and PDF report. Sign in as a borrower to see only your own.

The personas are described in [`data/synthetic/`](data/synthetic/README.md).

## Run without Docker

You need the .NET 10 SDK, Node 22+, MySQL 8 and Flutter (stable).

```sql
-- once, in MySQL: matches api/CreditBridge.Api/appsettings.Development.json
CREATE USER 'creditbridge'@'localhost' IDENTIFIED BY 'creditbridge-dev';
GRANT ALL PRIVILEGES ON creditbridge.* TO 'creditbridge'@'localhost';
```

```bash
# API → http://localhost:5017 (Development: demo data, admin password "admin-dev-password", OpenAPI at /openapi/v1.json)
cd api/CreditBridge.Api && dotnet run

# Web → http://localhost:4200
cd web && npm ci && npm start

# Mobile: Android emulator (10.0.2.2 is the emulator's address for your machine)
cd mobile && flutter pub get && flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5017
# Physical phone on the same Wi-Fi: use your computer's LAN IP instead, e.g. http://192.168.1.10:5017
```

## How scoring works

| Factor | Weight | Rewards |
|---|---|---|
| Income stability | 25% | Regular income, positive savings rate |
| Balance health | 20% | Healthy average and minimum balances, low volatility |
| Transaction frequency | 15% | Active, consistent use |
| Spending discipline | 15% | Savings, regular bill payments |
| Risk indicators | 15% | No near-zero balances, rapid spending or gambling |
| Account activity | 10% | Diverse counterparties, regular usage |

- **Transparent by default.** The rule-based formula ([`CreditScoreFormula.cs`](api/CreditBridge.Api/Classes/CreditScoreFormula.cs)) is the official score. `GET /credit-scores/formula` documents it, and `GET /credit-scores/{id}/explain` explains each factor in plain English with a tip for improving it.
- **ML as a cross-check, not an oracle.** An ML.NET FastTree model is trained on synthetic profiles *labelled by the formula*. On a held-out set it reproduces the formula within an average of **17.5 points (1.74% of the scale, R² 0.96)**. That shows consistency, not predictive power. The [model card](docs/MODEL_CARD.md) explains why, and where the model diverges.
- **Duplicate detection** in four tiers: same transaction ID → same amount, receiver and time window → same day → SMS text similarity.

## Consent and privacy

- Borrowers grant **time-limited, type-specific** consent to a named lender. They can revoke it at any time, and a daily job expires old consents.
- A lender officer can read a borrower's credit data only while consent to *their* lender is active. Admins can see everything; borrowers see only their own data. See [who can see what](docs/architecture.md#who-can-see-what).
- Every credit inquiry and consent change is written to an audit log. Users can export their data.

## Project status and limitations

**Works:**
- the full borrower → consent → lender flow
- scoring, explanations, PDF reports and duplicate detection
- background jobs
- Docker and CI
- 64 automated tests

**Not done (honest list):**
- no real data, pilot or repayment validation
- no fairness auditing
- live provider integrations are simulated
- no field-level encryption, and no per-account lockout (only per-IP rate limiting)
- short histories are not penalised
- English only
- the dashboard has no dedicated lender lookup screen yet; lenders use the API (`/lenders/inquire`), which the dashboard's service layer already wraps

Details are in [`SECURITY.md`](SECURITY.md) and the [model card](docs/MODEL_CARD.md).

## Repository layout

```
api/        ASP.NET Core API (+ CreditBridge.Api.Tests)
web/        Angular dashboard
mobile/     Flutter Android app
data/       synthetic fixtures and demo personas
docs/       dissertation summary, model card, architecture
```

Run the tests:

```bash
cd api && dotnet test                  # 37 tests
cd web && npx ng test --watch=false    # 11 tests
cd mobile && flutter test              # 16 tests
```

See [`docs/architecture.md`](docs/architecture.md) for the design, and [`CONTRIBUTING.md`](CONTRIBUTING.md) to help.

## Research background

The project comes from my dissertation, *AI-Driven Credit Scoring Models for Enhancing Financial Inclusion of the Unbanked in Zimbabwe through Mobile Money and Telecommunication Data*. A [summary](docs/dissertation-summary.md) is in this repo, including the objectives that were **not** met. The full text isn't published here. Contact me, or consult the University of Zimbabwe Library.

If you use this work, please cite it ([`CITATION.cff`](CITATION.cff)).

## Licence

Code: [MIT](LICENSE). Documentation: [CC BY 4.0](LICENSE-docs).

## Author

**Takunda Nyan'ara**, full-stack developer in Harare, Zimbabwe · GitHub [@NDITAKUNDA](https://github.com/NDITAKUNDA)
