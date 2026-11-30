# Architecture

## System

```mermaid
flowchart LR
    subgraph Phone["Android phone"]
        SMS["Mobile-money SMS<br/>(EcoCash, OneMoney, Telecash,<br/>InnBucks, CABS)"] --> Parser["On-device SMS parser"]
        Parser --> App["Flutter app<br/>borrower"]
    end

    subgraph Browser
        Web["Angular dashboard<br/>admin · lender"]
    end

    subgraph API["ASP.NET Core API (:5017)"]
        Auth["JWT auth +<br/>permission policies"] --> ACL["Record-level<br/>access control"]
        ACL --> Features["Transaction analysis<br/>(feature engineering)"]
        Features --> Formula["CreditScoreFormula<br/>6 factors → 0–1000"]
        Features --> ML["ML.NET FastTree<br/>cross-check"]
        Formula --> Explain["Plain-English<br/>explanations"]
        Formula --> PDF["QuestPDF<br/>credit report"]
        ACL --> Consent["Consent service"]
        Consent --> Audit["Audit log"]
        Dup["Duplicate detection<br/>(4 tiers)"]
        Mock["Mock provider<br/>(simulated feeds)"]
        Jobs["Background jobs:<br/>weekly rescoring,<br/>daily consent expiry"]
    end

    DB[("MySQL")]

    App -- "REST + JWT" --> Auth
    Web -- "REST + JWT" --> Auth
    API --> DB
```

## A lender looks up a borrower's score

```mermaid
sequenceDiagram
    actor B as Borrower (app)
    actor L as Lender officer (dashboard)
    participant API
    participant DB as MySQL

    B->>API: POST /consent/grant (lender, CreditScoreAccess, expiry)
    API->>DB: store consent + audit entry
    L->>API: POST /lenders/inquire/{userId}?lenderId=...
    API->>DB: does the caller work for this lender?
    alt not a member of that lender
        API-->>L: 403
    else member
        API->>DB: active, unexpired, unrevoked consent?
        alt no consent
            API-->>L: 403 "User has not granted credit score access"
        else consent
            API->>DB: write CreditInquiry audit entry
            API-->>L: score, tier, six factors
        end
    end
```

## Who can see what

Permission policies (e.g. `CreditScores.View`) decide what *kind* of data a role may read. `Classes/AccessControl.cs` decides *whose*:

| Caller | Own data | Another borrower's credit data | Lender records |
|---|---|---|---|
| Admin / SuperAdmin | ✓ | ✓ | ✓ |
| Borrower | ✓ | ✗ | ✗ |
| Lender officer | – | ✓ only while that borrower has active consent to the officer's lender | only their own lender |

## Repository layout

| Path | What |
|---|---|
| `api/CreditBridge.Api` | REST API. Controllers → services → EF Core (lazy-loading proxies) → MySQL. Migrations run at startup. |
| `api/CreditBridge.Api/Classes/CreditScoreFormula.cs` | The scoring formula, the single source of truth |
| `api/CreditBridge.Api/Data/StartupSeeder.cs` | Admin password and synthetic demo data |
| `api/CreditBridge.Api.Tests` | xUnit tests (in-memory EF) |
| `web` | Angular 21 standalone components, Tailwind + DaisyUI. API URL comes from `public/config.json` at runtime. |
| `mobile` | Flutter (Android). API URL from `--dart-define=API_BASE_URL`. |
| `data/synthetic` | Synthetic SMS fixtures and demo persona documentation |

Conventions worth knowing:
- JSON uses **PascalCase** (`PropertyNamingPolicy = null`), and the web and mobile models match it.
- Routes are action-style (`/transactions/get-all`, `/currencies/create`).
- List endpoints take `page`, `pageSize` (10–250), `searchValue` and `sortDirection`.
