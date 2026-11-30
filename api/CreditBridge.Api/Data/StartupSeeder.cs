using creditbridgebackend.Classes;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Data
{
    /// <summary>
    /// Runs after migrations on startup:
    ///  1. Replaces the seeded admin's legacy password hash with a bcrypt hash of ADMIN_SEED_PASSWORD.
    ///  2. When SEED_DEMO=true, creates SYNTHETIC demo borrowers, a demo lender, consents and
    ///     transactions so the whole system can be explored end to end.
    /// Every demo record is invented. None of it describes a real person, phone number or account.
    /// </summary>
    public static class StartupSeeder
    {
        public const int AdminUserId = 1;
        private const int UserRoleId = 3;
        private const int LenderRoleId = 4;
        private const int EcoCashProviderId = 1;
        private const int UsdCurrencyId = 1;

        public static async Task RunAsync(IServiceProvider services, IConfiguration config, ILogger logger)
        {
            var db = services.GetRequiredService<dbContext>();

            await EnsureAdminPasswordAsync(db, config, logger);

            if (bool.TryParse(config["SEED_DEMO"], out var seedDemo) && seedDemo)
            {
                var scoring = services.GetRequiredService<ICreditScoringService>();
                var demoPassword = config["DEMO_PASSWORD"];
                if (string.IsNullOrWhiteSpace(demoPassword)) demoPassword = "demo-password-123";
                await SeedDemoAsync(db, scoring, demoPassword, logger);
            }
        }

        private static async Task EnsureAdminPasswordAsync(dbContext db, IConfiguration config, ILogger logger)
        {
            var admin = await db.Users.FirstOrDefaultAsync(u => u.Id == AdminUserId);
            if (admin == null || !Encryption.IsLegacyHash(admin.Password)) return;

            var password = config["ADMIN_SEED_PASSWORD"];
            if (string.IsNullOrWhiteSpace(password))
            {
                logger.LogWarning("The 'sysadmin' account has no usable password. Set ADMIN_SEED_PASSWORD and restart to enable it.");
                return;
            }

            admin.Password = Encryption.HashPassword(password);
            admin.UpdatedAt = DateTime.Now;
            await db.SaveChangesAsync();
            logger.LogInformation("Set the 'sysadmin' password from ADMIN_SEED_PASSWORD.");
        }

        // ------------------------------------------------------------------ demo data

        /// <summary>Behavioural profile used to generate a synthetic transaction history.</summary>
        public sealed record Persona(
            string UserName,
            string Label,
            string Description,
            decimal IncomeAmount,
            int IncomeEveryDays,
            double IncomeMissProbability,
            double SpendsPerWeek,
            decimal SpendMean,
            decimal StartBalance,
            bool Gambles,
            int HistoryDays,
            bool GrantsLenderConsent);

        public static readonly IReadOnlyList<Persona> Personas = new[]
        {
            new Persona("demo.steady",    "Steady Trader",   "Market trader with frequent, regular takings and modest daily spending.",
                IncomeAmount: 60m,  IncomeEveryDays: 3,  IncomeMissProbability: 0.05, SpendsPerWeek: 6,  SpendMean: 12m, StartBalance: 80m,  Gambles: false, HistoryDays: 90, GrantsLenderConsent: true),
            new Persona("demo.gig",       "Gig Worker",      "Irregular gig income: some weeks paid, some weeks not.",
                IncomeAmount: 90m,  IncomeEveryDays: 5,  IncomeMissProbability: 0.45, SpendsPerWeek: 5,  SpendMean: 15m, StartBalance: 30m,  Gambles: false, HistoryDays: 90, GrantsLenderConsent: true),
            new Persona("demo.overdraft", "Overdraft-Prone", "Spends close to zero balance often and places small weekly bets.",
                IncomeAmount: 50m,  IncomeEveryDays: 7,  IncomeMissProbability: 0.20, SpendsPerWeek: 10, SpendMean: 14m, StartBalance: 10m,  Gambles: true,  HistoryDays: 90, GrantsLenderConsent: true),
            new Persona("demo.saver",     "Monthly Saver",   "One monthly income, low spending and a growing balance.",
                IncomeAmount: 400m, IncomeEveryDays: 30, IncomeMissProbability: 0.00, SpendsPerWeek: 3,  SpendMean: 15m, StartBalance: 200m, Gambles: false, HistoryDays: 90, GrantsLenderConsent: true),
            new Persona("demo.thinfile",  "Thin File",       "New user with only two weeks of history. Has NOT granted lender consent.",
                IncomeAmount: 20m,  IncomeEveryDays: 7,  IncomeMissProbability: 0.00, SpendsPerWeek: 2,  SpendMean: 6m,  StartBalance: 15m,  Gambles: false, HistoryDays: 14, GrantsLenderConsent: false),
        };

        private static async Task SeedDemoAsync(dbContext db, ICreditScoringService scoring, string demoPassword, ILogger logger)
        {
            if (await db.Users.AnyAsync(u => u.UserName == Personas[0].UserName))
            {
                logger.LogInformation("Demo data already present; skipping.");
                return;
            }

            var passwordHash = Encryption.HashPassword(demoPassword);

            var lender = new Lender
            {
                Name = "Demo Microfinance (synthetic)",
                RegistrationNumber = "DEMO-0001",
                ContactEmail = "lender@example.org",
                IsVerified = true,
                UpdatedBy = AdminUserId
            };
            db.Lenders.Add(lender);

            var lenderUser = NewUser("demo.lender", "Demo", "Lender Officer", 0, LenderRoleId, passwordHash);
            db.Users.Add(lenderUser);
            await db.SaveChangesAsync();

            db.LenderUsers.Add(new LenderUser { LenderId = lender.Id, UserId = lenderUser.Id });

            var borrowers = new List<User>();
            for (int i = 0; i < Personas.Count; i++)
            {
                var p = Personas[i];
                var user = NewUser(p.UserName, "Demo", p.Label, i + 1, UserRoleId, passwordHash);
                db.Users.Add(user);
                borrowers.Add(user);
            }
            await db.SaveChangesAsync();

            for (int i = 0; i < Personas.Count; i++)
            {
                var p = Personas[i];
                var user = borrowers[i];
                db.Transactions.AddRange(GenerateTransactions(user.Id, p, seed: 1000 + i, today: DateTime.Today));

                if (p.GrantsLenderConsent)
                {
                    db.UserConsents.Add(new UserConsent
                    {
                        UserId = user.Id,
                        LenderId = lender.Id,
                        ConsentType = ConsentType.CreditScoreAccess,
                        ExpiresAt = DateTime.Now.AddDays(90)
                    });
                }
            }
            await db.SaveChangesAsync();

            foreach (var user in borrowers)
            {
                await scoring.CalculateScoreAsync(user.Id, AdminUserId);
            }

            logger.LogInformation("Seeded {Count} synthetic demo borrowers, 1 demo lender and their transactions.", borrowers.Count);
        }

        private static User NewUser(string userName, string first, string last, int index, int roleId, string passwordHash) => new User
        {
            RoleId = roleId,
            FirstName = first,
            LastName = last,
            UserName = userName,
            Email = $"{userName}@example.org",
            Password = passwordHash,
            Phone = $"000000{index:D4}",      // deliberately not a valid phone number
            Province = "Harare",
            District = "Harare",
            OccupationCategory = (int)OccupationCategory.Unknown,
            PrimaryMobilePlatform = (int)TransactionPlatform.Unknown,
            YearsUsing = 2,
            KycStatus = (int)KycStatus.Pending,
            UpdatedBy = AdminUserId
        };

        /// <summary>
        /// Deterministically generates a synthetic transaction history for a persona.
        /// Same persona + seed + date always gives the same transactions.
        /// </summary>
        public static List<Transaction> GenerateTransactions(int userId, Persona p, int seed, DateTime today)
        {
            var rng = new Random(seed);
            var txns = new List<Transaction>();
            decimal balance = p.StartBalance;
            int n = 0;
            var start = today.AddDays(-p.HistoryDays);

            void Add(DateTime when, decimal amount, TransactionDirection dir, TransactionType type, Category cat,
                     MerchantCategoryCode mcc, string counterparty, bool recurring = false)
            {
                amount = Math.Round(amount, 2);
                if (amount <= 0) return;
                balance += dir == TransactionDirection.In ? amount : -amount;
                txns.Add(new Transaction
                {
                    UserId = userId,
                    ProviderId = EcoCashProviderId,
                    CurrencyId = UsdCurrencyId,
                    Amount = amount,
                    Date = when,
                    Balance = Math.Round(balance, 2),
                    Direction = dir,
                    Type = type,
                    Category = cat,
                    MerchantCategoryCode = mcc,
                    IsRecurring = recurring,
                    ReceiverName = counterparty,
                    MerchantName = dir == TransactionDirection.Out ? counterparty : null,
                    ExternalTransactionId = $"DEMO-{p.UserName}-{++n:D4}",
                    ReferenceNumber = $"DEMO{seed}{n:D4}"
                });
            }

            for (int d = 0; d <= p.HistoryDays; d++)
            {
                var day = start.AddDays(d);

                if (d % p.IncomeEveryDays == 0 && rng.NextDouble() >= p.IncomeMissProbability)
                {
                    var amount = p.IncomeAmount * (decimal)(0.85 + rng.NextDouble() * 0.3);
                    Add(day.AddHours(9), amount, TransactionDirection.In, TransactionType.PeerToPeer, Category.Income,
                        MerchantCategoryCode.MobileMoney, "Customer payment (synthetic)");
                }

                if (day.Day == 1)
                {
                    Add(day.AddHours(10), Math.Min(20m, Math.Max(0, balance - 1m)), TransactionDirection.Out, TransactionType.BillPayment,
                        Category.Utilities, MerchantCategoryCode.Electricity, "Electricity bill (synthetic)", recurring: true);
                }

                if (day.DayOfWeek == DayOfWeek.Monday)
                {
                    Add(day.AddHours(8), Math.Min(3m, Math.Max(0, balance - 0.5m)), TransactionDirection.Out, TransactionType.Airtime,
                        Category.AirtimeAndData, MerchantCategoryCode.Telecommunications, "Airtime (synthetic)", recurring: true);
                }

                if (p.Gambles && day.DayOfWeek == DayOfWeek.Saturday)
                {
                    Add(day.AddHours(15), Math.Min(5m, Math.Max(0, balance - 0.2m)), TransactionDirection.Out, TransactionType.MerchantPayment,
                        Category.Entertainment, MerchantCategoryCode.SportsAndRecreation, "Sports betting (synthetic)");
                }

                if (rng.NextDouble() < p.SpendsPerWeek / 7.0)
                {
                    var (mcc, cat, name) = rng.Next(3) switch
                    {
                        0 => (MerchantCategoryCode.GroceryStores, Category.Shopping, "Grocery store (synthetic)"),
                        1 => (MerchantCategoryCode.Transport, Category.Transport, "Commuter transport (synthetic)"),
                        _ => (MerchantCategoryCode.FastFood, Category.FoodAndGroceries, "Food outlet (synthetic)")
                    };
                    var wanted = p.SpendMean * (decimal)(0.5 + rng.NextDouble());
                    // People can't spend money they don't have: cap at the balance, leaving cents behind.
                    Add(day.AddHours(12 + rng.Next(8)), Math.Min(wanted, Math.Max(0, balance - 0.3m)), TransactionDirection.Out,
                        TransactionType.MerchantPayment, cat, mcc, name);
                }
            }

            return txns;
        }
    }
}
