# Contributing

Thanks for your interest. CreditBridge is a proof of concept, and fixes, tests and documentation improvements are all welcome.

## Getting set up

Follow **Run without Docker** in the [README](README.md), or use `docker compose up --build`. Read [`docs/architecture.md`](docs/architecture.md) before changing the API.

## Before you open a pull request

```bash
cd api && dotnet test
cd web && npx ng build && npx ng test --watch=false
cd mobile && flutter analyze && flutter test
```

CI runs the same checks plus a Docker Compose smoke test.

## Ground rules

- **No real personal or financial data, ever**: not in code, tests, fixtures, screenshots or issues. Use the synthetic personas and `data/synthetic/` fixtures. Use phone numbers like `0000000001` and emails at `example.org`.
- **Scoring changes go through `CreditScoreFormula.cs`**, the single source of truth. Update its tests, `GET /credit-scores/formula`, and `docs/MODEL_CARD.md` in the same PR.
- **New endpoints that take a user, lender or record id** must apply the record-level rules in `Classes/AccessControl.cs`. Permission policies alone don't decide *whose* data a caller may see.
- **Database changes:** add an EF Core migration (`dotnet ef migrations add <Name>` in `api/CreditBridge.Api`) and keep `HasData` values static.
- JSON is PascalCase, so keep the web (`web/src/app/contracts`) and mobile (`mobile/lib/models`) models in step with API DTOs.
- Keep claims honest. Don't describe the score as predictive of repayment; it hasn't been validated.

## Commit messages

Use short, imperative [Conventional Commits](https://www.conventionalcommits.org/) prefixes: `feat:`, `fix:`, `test:`, `docs:`, `ci:`, `build:`, `chore:`.

## Security issues

Please don't open public issues for vulnerabilities. See [SECURITY.md](SECURITY.md).
