using creditbridgebackend.Enums;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Models
{
    public class dbContext : DbContext
    {
        public DbSet<User> Users { get; set; }
        public DbSet<Role> Roles { get; set; }
        public DbSet<Currency> Currencies { get; set; }
        public DbSet<Provider> Providers { get; set; }
        public DbSet<Transaction> Transactions { get; set; }
        public DbSet<CreditScore> CreditScores { get; set; }
        public DbSet<CreditScoreFactor> CreditScoreFactors { get; set; }
        public DbSet<Lender> Lenders { get; set; }
        public DbSet<CreditApplication> CreditApplications { get; set; }
        public DbSet<AuditLog> AuditLogs { get; set; }
        public DbSet<UserConsent> UserConsents { get; set; }
        public DbSet<Notification> Notifications { get; set; }
        public DbSet<LenderUser> LenderUsers { get; set; }
        public DbSet<TransactionDuplicate> TransactionDuplicates { get; set; }

        public dbContext(DbContextOptions<dbContext> options) : base(options)
        {
        }

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            foreach (var relationship in modelBuilder.Model.GetEntityTypes().SelectMany(e => e.GetForeignKeys()))
            {
                relationship.DeleteBehavior = DeleteBehavior.Restrict;
            }

            // TransactionDuplicate — two FK relationships to the same Transaction table
            // need explicit configuration to avoid ambiguous cascade paths.
            modelBuilder.Entity<TransactionDuplicate>(entity =>
            {
                entity.HasOne(d => d.OriginalTransaction)
                      .WithMany()
                      .HasForeignKey(d => d.OriginalTransactionId)
                      .OnDelete(DeleteBehavior.Restrict);

                entity.HasOne(d => d.SuspectedDuplicateTransaction)
                      .WithMany()
                      .HasForeignKey(d => d.SuspectedDuplicateTransactionId)
                      .OnDelete(DeleteBehavior.Restrict);

                entity.HasOne(d => d.User)
                      .WithMany()
                      .HasForeignKey(d => d.UserId)
                      .OnDelete(DeleteBehavior.Restrict);
            });

            modelBuilder.Entity<Role>(entity =>
            {
                entity.HasData(
                    new Role
                    {
                        Id = 1,
                        Title = "SuperAdmin",
                        Permissions = "ALL",
                        Description = "System Super Administrator (Template)",
                        IsDeleted = false,
                        UpdatedBy = 0,
                        CreatedDate = new DateTime(2025, 1, 28),
                        UpdatedAt = new DateTime(2025, 1, 28)
                    },
                    new Role
                    {
                        Id = 2,
                        Title = "Admin",
                        Permissions = "Users.View,Users.Create,Users.Edit,Users.Delete",
                        Description = "Company Administrator (Template)",
                        IsDeleted = false,
                        UpdatedBy = 0,
                        CreatedDate = new DateTime(2025, 1, 28),
                        UpdatedAt = new DateTime(2025, 1, 28)
                    },
                    new Role
                    {
                        Id = 3,
                        Title = "User",
                        Permissions = "Transactions.View,Transactions.Create,CreditScores.View,CreditApplications.View,CreditApplications.Create,Consent.View,Consent.Create,Consent.Delete,CreditScores.View,Currencies.View,Providers.View,CreditScores.View,CreditScores.Create,CreditScores.Edit,CreditApplications.View,CreditApplications.Create,Consent.View,Consent.Create,Consent.Delete",
                        Description = "Standard User",
                        IsDeleted = false,
                        UpdatedBy = 0,
                        CreatedDate = new DateTime(2025, 1, 28),
                        UpdatedAt = new DateTime(2025, 1, 28)
                    },
                    new Role
                    {
                        Id = 4,
                        Title = "Lender",
                        Permissions = "CreditScores.View,CreditApplications.View,CreditApplications.Edit,Lenders.View,AuditLogs.View",
                        Description = "Lending Institution",
                        IsDeleted = false,
                        UpdatedBy = 0,
                        CreatedDate = new DateTime(2025, 1, 28),
                        UpdatedAt = new DateTime(2025, 1, 28)
                    });
            });

            modelBuilder.Entity<User>(entity =>
            {
                entity.HasData(
                    new User
                    {
                        Id = 1,
                        RoleId = 1,
                        FirstName = "System",
                        LastName = "Admin",
                        UserName = "sysadmin",
                        // Fixed timestamps (matching the migration snapshot) keep the model deterministic.
                        CreatedDate = new DateTime(2026, 4, 11, 11, 48, 28, 355, DateTimeKind.Local).AddTicks(9950),
                        LastLogin = new DateTime(2026, 4, 11, 11, 48, 28, 355, DateTimeKind.Local).AddTicks(9946),
                        UpdatedAt = new DateTime(2026, 4, 11, 11, 48, 28, 355, DateTimeKind.Local).AddTicks(9951),
                        Email = "sysadmin@creditbridge.co.zw",
                        Password = "22d912d8004b31868870c2c88c047464",
                        Phone = "0772194123",
                        DateofBirth = new DateTime(2025, 1, 28),
                        Province = "Harare",
                        District = "Harare",
                        OccupationCategory = (int)OccupationCategory.Unknown,
                        PrimaryMobilePlatform = (int)TransactionPlatform.Unknown,
                        YearsUsing = 1
                    });
            });

            modelBuilder.Entity<Currency>(entity =>
            {
                entity.HasData(
                    new Currency
                    {
                        Id = 1,
                        Name = "USD",
                        Code = "$",
                        UpdatedBy = 1,
                        CreatedDate = new DateTime(2026, 4, 11, 11, 48, 28, 357, DateTimeKind.Local).AddTicks(9186),
                        UpdatedAt = new DateTime(2026, 4, 11, 11, 48, 28, 357, DateTimeKind.Local).AddTicks(9191)
                    });
            });

            modelBuilder.Entity<Provider>(entity =>
            {
                entity.HasData(
                    new Provider
                    {
                        Id = 1,
                        Name = "Ecocash",
                        Type = FinancialAccountType.MobileMoney,
                        Color = "Green",
                        Country = "Zimbabwe",
                        UpdatedBy = 1,
                        CreatedDate = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(2392),
                        UpdatedAt = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(2395)
                    },
                    new Provider
                    {
                        Id = 2,
                        Name = "OneMoney",
                        Type = FinancialAccountType.MobileMoney,
                        Color = "Orange",
                        Country = "Zimbabwe",
                        UpdatedBy = 1,
                        CreatedDate = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(3654),
                        UpdatedAt = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(3655)
                    },
                    new Provider
                    {
                        Id = 3,
                        Name = "Telecash",
                        Type = FinancialAccountType.MobileMoney,
                        Color = "Yellow",
                        Country = "Zimbabwe",
                        UpdatedBy = 1,
                        CreatedDate = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(3657),
                        UpdatedAt = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(3658)
                    },
                    new Provider
                    {
                        Id = 4,
                        Name = "CABS",
                        Type = FinancialAccountType.MobileMoney,
                        Color = "Blue",
                        Country = "Zimbabwe",
                        UpdatedBy = 1,
                        CreatedDate = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(3659),
                        UpdatedAt = new DateTime(2026, 4, 11, 11, 48, 28, 358, DateTimeKind.Local).AddTicks(3659)
                    });
            });
        }
    }
}
