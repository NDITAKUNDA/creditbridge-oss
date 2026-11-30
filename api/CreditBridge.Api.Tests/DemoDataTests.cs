using creditbridgebackend.Classes;
using creditbridgebackend.Data;
using creditbridgebackend.Enums;

namespace CreditBridge.Api.Tests;

public class DemoDataTests
{
    private static readonly DateTime Today = new(2026, 11, 30);

    [Fact]
    public void Generation_is_deterministic()
    {
        var p = StartupSeeder.Personas[0];
        var a = StartupSeeder.GenerateTransactions(1, p, seed: 1000, today: Today);
        var b = StartupSeeder.GenerateTransactions(1, p, seed: 1000, today: Today);
        Assert.Equal(a.Select(t => (t.Date, t.Amount, t.Balance)), b.Select(t => (t.Date, t.Amount, t.Balance)));
    }

    [Fact]
    public void Balances_never_go_negative_and_ids_are_unique()
    {
        for (int i = 0; i < StartupSeeder.Personas.Count; i++)
        {
            var txns = StartupSeeder.GenerateTransactions(1, StartupSeeder.Personas[i], seed: 1000 + i, today: Today);
            Assert.NotEmpty(txns);
            Assert.All(txns, t => Assert.True(t.Balance >= 0, $"{StartupSeeder.Personas[i].UserName}: negative balance"));
            Assert.Equal(txns.Count, txns.Select(t => t.ExternalTransactionId).Distinct().Count());
            Assert.All(txns, t => Assert.StartsWith("DEMO-", t.ExternalTransactionId));
        }
    }

    [Fact]
    public void Only_the_overdraft_persona_gambles()
    {
        foreach (var p in StartupSeeder.Personas)
        {
            var txns = StartupSeeder.GenerateTransactions(1, p, seed: 7, today: Today);
            var gambles = txns.Any(t => t.MerchantCategoryCode == MerchantCategoryCode.SportsAndRecreation);
            Assert.Equal(p.Gambles, gambles);
        }
    }

    [Fact]
    public void Only_the_thin_file_persona_withholds_consent()
    {
        Assert.Single(StartupSeeder.Personas, p => !p.GrantsLenderConsent);
        Assert.False(StartupSeeder.Personas.Single(p => p.UserName == "demo.thinfile").GrantsLenderConsent);
    }
}
