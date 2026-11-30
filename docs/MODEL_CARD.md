# Model card: CreditBridge score

CreditBridge produces two numbers for a user. This card covers both.

| | Rule-based score (authoritative) | ML cross-check |
|---|---|---|
| What | Transparent six-factor weighted formula, 0–1000 | ML.NET FastTree regression |
| Code | `api/CreditBridge.Api/Classes/CreditScoreFormula.cs` | `api/CreditBridge.Api/Services/MLCreditScoringService.cs` |
| Exposed at | `GET /credit-scores/{userId}`, `GET /credit-scores/formula` | `GET /credit-scores/{userId}/ml-crosscheck`, `GET /credit-scores/model-info` |
| Status | Proof of concept, **not validated** | Consistency check only |

## Intended use

- Education, demos and portfolio review.
- Research into **explainable, consent-based** alternative credit scoring.
- A starting point for a team that would validate the approach on real, consented, labelled data.

## Out of scope: do not use it for

- **Any real lending decision**, or any decision about a real person's access to credit, employment, insurance, housing or services.
- Scoring anyone who has not given informed, revocable consent.
- Surveillance, debt collection targeting, or ranking people by inferred behaviour.
- Claims that the score "predicts repayment". Nothing in this project shows that.

## How the score works

Six sub-scores (0–100) are weighted and multiplied by 10:

| Factor | Weight | Inputs |
|---|---|---|
| Income stability | 25% | Estimated monthly income (capped at 500), savings rate (capped at 50%) |
| Balance health | 20% | Average balance, 30-day minimum balance, balance volatility |
| Transaction frequency | 15% | Transactions per week (capped at 20) |
| Spending discipline | 15% | Savings rate, share of recurring expenses |
| Risk indicators | 15% | Near-zero-balance events, rapid-spending events, gambling merchant codes |
| Account activity | 10% | Number of distinct counterparties, weekend share of transactions |

The weights and caps were **chosen by the author**, guided by the literature. They were not learned from data. Every score comes with plain-English factor explanations (`GET /credit-scores/{userId}/explain`).

## Training data (ML cross-check)

- 2,000 **synthetic** feature vectors drawn uniformly at random (seed 42).
- **Labels are produced by the rule-based formula itself.** The model can therefore only learn to imitate the formula. It cannot discover anything the formula doesn't already encode.
- No real person's data was used at any point. No real repayment outcomes exist.

## Evaluation

Held-out 20% split, seed 42, reproducible with `dotnet test` (see `MLCreditScoringServiceTests`):

| Metric | Value |
|---|---|
| Training / test rows | 1,599 / 401 |
| Mean absolute error | 17.5 points (1.74% of the 0–1000 scale) |
| RMSE | 22.3 points |
| R² | 0.960 |
| Predictions within 50 points | 97.3% |

**What this means:** the model reproduces the formula well on data that looks like its training data. It is a regression test for the formula, not evidence of predictive validity.

**Outside the training distribution**, the five synthetic demo personas (generated to resemble realistic behaviour) gave:

| Persona | Rule-based | ML | Difference |
|---|---|---|---|
| Monthly saver | 723 | 713 | −10 |
| Steady trader | 710 | 708 | −2 |
| Thin file (2 weeks) | 497 | not measured | – |
| Gig worker | 301 | 340 | +39 |
| Overdraft-prone | 220 | 316 | **+96** |

The model is least reliable at the extremes. Uniform random training data under-represents realistic combinations, such as frequent near-zero balances together with gambling. The API flags any disagreement above 50 points.

## Known limitations

- **No validation against repayment.** The core claim of any credit score is untested.
- **Short histories aren't penalised.** A user with two weeks of data scores around 500, and an empty history scores 210 because the "no volatility" and "no risk events" components default high. A real system needs a minimum-data rule or explicit uncertainty.
- **USD only.** Currency instability and multi-currency wallets (ZWL/ZiG) are not modelled.
- **SMS parsing accuracy** has not been measured on real messages. The fixtures are synthetic.
- **No fairness metrics** are computed.

## Bias and fairness risks

These risks are reasoned, not measured. They should be tested before any real use.

- **The informal sector is penalised by design.** Income stability and recurring-expense factors reward regular salaries and bills, the pattern of formal employment. The informal traders and farmers this project targets have seasonal, lumpy income and may be scored down for it.
- **Cultural assumptions are built in.** The weekend-activity and "gambling" (sports and recreation merchant codes) penalties encode value judgements that may not reflect repayment behaviour.
- **Proxy discrimination.** Spending categories, counterparties, location (province and district are stored) and transaction timing can correlate with gender, ethnicity, religion, disability or rural residence.
- **Exclusion by channel.** The data comes from Android SMS. People with feature phones, shared phones, or cash-only lives are invisible or mis-scored.
- **Shared phones and wallets.** One wallet may reflect a household, not an individual.
- **Feedback loops.** Low scores mean less credit, which means fewer transactions, which means lower scores.

## Before any real-world use, at minimum

1. Consented, labelled repayment data from real lenders, with ethics approval.
2. Re-derive or learn the weights from that data, and report AUC-ROC, calibration and error by subgroup.
3. Fairness auditing (demographic parity, equalised odds) across gender, age and location, with mitigation.
4. A minimum-history rule and a confidence measure on each score.
5. SHAP or similar attributions for any learned model, plus human review and appeal processes.
6. Review under Zimbabwe's Data Protection Act and RBZ guidance.
