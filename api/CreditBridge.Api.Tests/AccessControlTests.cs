using creditbridgebackend.Classes;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;

namespace CreditBridge.Api.Tests;

/// <summary>Record-level access rules that stop lenders and other borrowers bypassing consent.</summary>
public class AccessControlTests
{
    private const int UserRole = 3;
    private const int LenderRole = 4;

    private sealed record World(dbContext Db, User Admin, User Borrower, User OtherBorrower, User LenderStaff, User OtherLenderStaff, Lender Lender, Lender OtherLender);

    private static World Build()
    {
        var db = TestDb.Create();
        var admin = db.Users.Single(u => u.Id == 1);
        var borrower = TestDb.AddUser(db, "borrower", UserRole);
        var other = TestDb.AddUser(db, "other.borrower", UserRole);
        var staff = TestDb.AddUser(db, "lender.staff", LenderRole);
        var otherStaff = TestDb.AddUser(db, "other.staff", LenderRole);

        var lender = new Lender { Name = "Lender A", RegistrationNumber = "A", ContactEmail = "a@example.org" };
        var otherLender = new Lender { Name = "Lender B", RegistrationNumber = "B", ContactEmail = "b@example.org" };
        db.Lenders.AddRange(lender, otherLender);
        db.SaveChanges();

        db.LenderUsers.AddRange(
            new LenderUser { LenderId = lender.Id, UserId = staff.Id },
            new LenderUser { LenderId = otherLender.Id, UserId = otherStaff.Id });
        db.SaveChanges();

        return new World(db, admin, borrower, other, staff, otherStaff, lender, otherLender);
    }

    private static void Consent(World w, int lenderId, ConsentType type = ConsentType.CreditScoreAccess,
        DateTime? expires = null, DateTime? revoked = null, bool active = true)
    {
        w.Db.UserConsents.Add(new UserConsent
        {
            UserId = w.Borrower.Id,
            LenderId = lenderId,
            ConsentType = type,
            ExpiresAt = expires ?? DateTime.Now.AddDays(30),
            RevokedAt = revoked,
            IsActive = active
        });
        w.Db.SaveChanges();
    }

    [Fact]
    public async Task Borrower_sees_own_data_but_not_another_borrowers()
    {
        var w = Build();
        Assert.True(await AccessControl.CanViewCreditDataAsync(w.Db, w.Borrower, w.Borrower.Id));
        Assert.False(await AccessControl.CanViewCreditDataAsync(w.Db, w.OtherBorrower, w.Borrower.Id));
    }

    [Fact]
    public async Task Admin_sees_everyone()
    {
        var w = Build();
        Assert.True(AccessControl.IsAdmin(w.Admin));
        Assert.True(await AccessControl.CanViewCreditDataAsync(w.Db, w.Admin, w.Borrower.Id));
    }

    [Fact]
    public async Task Lender_without_consent_is_refused()
    {
        var w = Build();
        Assert.False(await AccessControl.CanViewCreditDataAsync(w.Db, w.LenderStaff, w.Borrower.Id));
    }

    [Theory]
    [InlineData(ConsentType.CreditScoreAccess)]
    [InlineData(ConsentType.FullProfileAccess)]
    public async Task Lender_with_active_consent_is_allowed(ConsentType type)
    {
        var w = Build();
        Consent(w, w.Lender.Id, type);
        Assert.True(await AccessControl.CanViewCreditDataAsync(w.Db, w.LenderStaff, w.Borrower.Id));
    }

    [Fact]
    public async Task Consent_to_one_lender_does_not_help_another_lender()
    {
        var w = Build();
        Consent(w, w.Lender.Id);
        Assert.False(await AccessControl.CanViewCreditDataAsync(w.Db, w.OtherLenderStaff, w.Borrower.Id));
    }

    [Fact]
    public async Task Transaction_only_consent_does_not_grant_score_access()
    {
        var w = Build();
        Consent(w, w.Lender.Id, ConsentType.TransactionDataAccess);
        Assert.False(await AccessControl.CanViewCreditDataAsync(w.Db, w.LenderStaff, w.Borrower.Id));
    }

    [Fact]
    public async Task Expired_revoked_or_inactive_consent_is_refused()
    {
        var expired = Build();
        Consent(expired, expired.Lender.Id, expires: DateTime.Now.AddMinutes(-1));
        Assert.False(await AccessControl.CanViewCreditDataAsync(expired.Db, expired.LenderStaff, expired.Borrower.Id));

        var revoked = Build();
        Consent(revoked, revoked.Lender.Id, revoked: DateTime.Now.AddDays(-1));
        Assert.False(await AccessControl.CanViewCreditDataAsync(revoked.Db, revoked.LenderStaff, revoked.Borrower.Id));

        var inactive = Build();
        Consent(inactive, inactive.Lender.Id, active: false);
        Assert.False(await AccessControl.CanViewCreditDataAsync(inactive.Db, inactive.LenderStaff, inactive.Borrower.Id));
    }

    [Fact]
    public async Task Staff_act_only_for_their_own_lender()
    {
        var w = Build();
        Assert.True(await AccessControl.ActsForLenderAsync(w.Db, w.LenderStaff, w.Lender.Id));
        Assert.False(await AccessControl.ActsForLenderAsync(w.Db, w.LenderStaff, w.OtherLender.Id));
        Assert.False(await AccessControl.ActsForLenderAsync(w.Db, w.Borrower, w.Lender.Id));
    }
}
