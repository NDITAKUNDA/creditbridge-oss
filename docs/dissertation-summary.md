# Dissertation summary

**AI-Driven Credit Scoring Models for Enhancing Financial Inclusion of the Unbanked in Zimbabwe through Mobile Money and Telecommunication Data**

Takunda Nyan'ara · BSc (Hons) Computer Science, University of Zimbabwe · HCS460 Capstone Project, 2026 · Supervisor: Mr T. Deve · Graded with a distinction

> This is a summary written for the repository. The full dissertation is not published here. To read it, contact the author through GitHub ([@NDITAKUNDA](https://github.com/NDITAKUNDA)) or consult the University of Zimbabwe Library.

## The problem

Formal credit in Zimbabwe depends on bank histories, payslips and collateral. That leaves out a large, economically active population: informal traders, gig workers and subsistence farmers whose financial lives run through mobile money (EcoCash, OneMoney, Telecash, InnBucks) rather than bank accounts. Lenders face "thin-file" applicants they cannot assess. Creditworthy people are turned away.

## Research questions

1. Can behavioural features engineered from mobile-money transactions produce a score that meaningfully separates borrowers who have no formal credit history?
2. How can a score be made transparent and explainable to borrowers and lenders without losing analytical value?
3. What architecture lets alternative scoring work within the consent and data-protection requirements of Zimbabwe's Data Protection Act?
4. To what extent can a rule-based scoring formula be cross-validated by a machine-learning model trained on the same features?

## Approach

A design-science project: knowledge comes from building and evaluating a working artefact. CreditBridge has three parts:

- **Android app (Flutter):** registration, consent management, on-device parsing of mobile-money SMS, and score display.
- **REST API (ASP.NET Core, MySQL):**
  - feature engineering;
  - a six-factor weighted score on a 0–1000 scale;
  - plain-English explanations of each factor;
  - consent-gated lender access with an audit log;
  - four-tier duplicate-transaction detection;
  - PDF credit reports;
  - background jobs that recalculate scores and expire consents.
- **Web dashboard (Angular):** for administrators and lenders.

| Factor | Weight | What it rewards |
|---|---|---|
| Income stability | 25% | Regular income and a positive savings rate |
| Balance health | 20% | Healthy average and minimum balances, low volatility |
| Transaction frequency | 15% | Active, consistent use |
| Spending discipline | 15% | Savings and regular bill payments |
| Risk indicators | 15% | Absence of near-zero balances, rapid spending and gambling |
| Account activity | 10% | Diverse counterparties, regular usage |

An ML.NET FastTree regression model is trained on 2,000 synthetic profiles labelled by the same formula. It serves as a consistency cross-check. The transparent formula stays the authoritative score.

> **Note on the proposal vs. the build.** The early chapters describe the originally proposed design: XGBoost or Random Forest models, SHAP explanations and a Python/scikit-learn pipeline. The implemented system uses a transparent rule-based formula, an ML.NET cross-check and plain-English factor explanations instead. Chapter 6 records this change.

## Data

There was **no real data**. The planned 50-user, six-month pilot and the microfinance (MFI) partnership did not happen within the project. The system was developed and evaluated on deterministic synthetic transactions from a mock provider service, plus synthetic profiles for the ML model. No participants were recruited.

## Results

- All planned integration and system test cases passed. Testing was manual.
- Score calculation took about 120–350 ms per user.
- The scoring logic behaved as intended. Regular income, savings and stable balances scored "Good" to "Very Good" (500–799). Irregular income with frequent near-zero balances scored below 300.
- **ML cross-check:** the dissertation reports agreement within about 3.2%. This repository adds a reproducible evaluation on a held-out 20% split (seed 42):
  - mean absolute error of **17.5 points (1.74% of the scale)**;
  - R² = 0.96;
  - 97% of predictions within 50 points.

  On realistic demo personas the model can diverge further (up to about 100 points). See the [model card](MODEL_CARD.md).
- **Duplicate detection:** every synthetic duplicate was caught by the ID, metadata and amount-and-receiver tiers. The SMS-similarity tier caught 8 of 10, missing two where the format differed and the similarity fell just below the 0.72 threshold.

## Objectives: what was and wasn't achieved

| Objective | Outcome |
|---|---|
| Secure, consent-based mobile app | Achieved |
| 20+ behavioural features | Achieved |
| Lender dashboard with real-time score retrieval | Achieved |
| Documented alignment with the Data Protection Act and RBZ guidance | Achieved (consent framework, audit log, data export) |
| Explainable scores | Achieved with plain-English factor explanations instead of SHAP |
| ML model with AUC-ROC ≥ 0.75 | Reframed: AUC is not meaningful for a regression cross-check on synthetic labels |
| SMS parsing > 95% accuracy | Partially: parsers exist for five providers, but accuracy was not measured on real messages |
| Fairness (demographic parity within 10%) | **Not achieved:** no automated fairness auditing |
| 50 pilot users over 6 months | **Not achieved** |
| Validation against real repayment outcomes | **Not achieved:** no MFI data |
| User acceptance testing ≥ 70% satisfaction | **Not achieved** |

## Limitations

- The ML model learns the formula from synthetic labels. It checks self-consistency and **cannot show that scores predict repayment**.
- Data ingestion is simulated. There is no live integration with EcoCash, OneMoney, Telecash or CABS.
- No rate limiting. Sensitive fields such as national ID and phone number are not encrypted at rest.
- Fairness auditing is not implemented, even though fairness is central to the project's stated aim.

## Future work

1. Live provider integrations, and measured SMS-parsing accuracy.
2. Partner with MFIs for repayment outcomes, retrain on real labels, and report AUC-ROC.
3. Automated fairness auditing (demographic parity, equalised odds) across gender and location.
4. Security hardening: rate limiting, field-level encryption, backups.
5. Structured user acceptance testing with borrowers and lenders.
6. SHAP explanations once a model is validated on real data.
7. Identity verification against national and provider records.

## Contribution

A context-specific, explainable and consent-governed framework for alternative credit scoring in Zimbabwe's mobile-money ecosystem:
- a transparent score as the primary output;
- plain-language explanations for every factor;
- explicit, time-limited, type-specific consent with full audit trails;
- duplicate detection to address a mobile-money data-quality problem.

It is a working proof of concept and a starting point for validation on real data, **not** a validated credit model.
