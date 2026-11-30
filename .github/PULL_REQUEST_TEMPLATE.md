## What and why

<!-- What does this change, and why? Link the issue: "Closes #123" -->

## How I tested it

<!-- Commands run, screenshots for UI changes (synthetic data only) -->

## Checklist

- [ ] `dotnet test`, `npx ng test --watch=false` and `flutter test` pass for the parts I changed
- [ ] New endpoints that take a user, lender or record id use `AccessControl` (record-level checks)
- [ ] Scoring changes are made in `CreditScoreFormula.cs`, with tests and `docs/MODEL_CARD.md` updated
- [ ] Database changes include an EF Core migration, and `HasData` values are static
- [ ] No real personal or financial data in code, tests, fixtures or screenshots
