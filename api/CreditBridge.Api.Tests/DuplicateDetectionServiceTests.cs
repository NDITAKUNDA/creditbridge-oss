using creditbridgebackend.Enums;
using creditbridgebackend.Models;
using creditbridgebackend.Services;

namespace CreditBridge.Api.Tests;

public class DuplicateDetectionServiceTests
{
    private static Transaction Tx(int userId, decimal amount, DateTime when, string? externalId = null,
        string? receiverPhone = "0000000001", string? sms = null, TransactionDirection dir = TransactionDirection.Out) => new()
    {
        UserId = userId,
        ProviderId = 1,
        CurrencyId = 1,
        Amount = amount,
        Date = when,
        Direction = dir,
        ReceiverPhone = receiverPhone,
        ExternalTransactionId = externalId,
        RawMessage = sms
    };

    private static async Task<List<TransactionDuplicate>> Detect(params Transaction[] txns)
    {
        var db = TestDb.Create();
        var user = TestDb.AddUser(db, "dup.user");
        foreach (var t in txns) t.UserId = user.Id;
        db.Transactions.AddRange(txns);
        await db.SaveChangesAsync();
        return await new DuplicateDetectionService(db).DetectDuplicatesForUserAsync(user.Id, detectedBy: 1);
    }

    private static readonly DateTime Noon = new(2026, 3, 2, 12, 0, 0);

    [Fact]
    public async Task Tier1_same_external_id_is_a_certain_duplicate()
    {
        var found = await Detect(
            Tx(0, 10m, Noon, externalId: "PP.0001"),
            Tx(0, 99m, Noon.AddDays(3), externalId: "pp.0001", receiverPhone: "0000000009"));

        var d = Assert.Single(found);
        Assert.Equal(DuplicateDetectionMethod.ExternalId, d.DetectionMethod);
        Assert.Equal(1.0, (double)d.SimilarityScore, precision: 3);
    }

    [Fact]
    public async Task Tier2_same_amount_and_receiver_within_five_minutes()
    {
        var found = await Detect(Tx(0, 10m, Noon), Tx(0, 10m, Noon.AddMinutes(3)));
        Assert.Equal(DuplicateDetectionMethod.ExactMetadata, Assert.Single(found).DetectionMethod);
    }

    [Fact]
    public async Task Tier3_same_amount_and_receiver_on_the_same_day()
    {
        var found = await Detect(Tx(0, 10m, Noon), Tx(0, 10m, Noon.AddHours(4)));
        Assert.Equal(DuplicateDetectionMethod.AmountAndReceiver, Assert.Single(found).DetectionMethod);
    }

    [Fact]
    public async Task Tier4_near_identical_sms_text_on_the_same_day()
    {
        const string sms1 = "USD 10.00 sent to DEMO PERSON B Approval Code: PP260102.1015.B00002. New balance is USD30.50";
        const string sms2 = "USD 10.00 sent to DEMO PERSON B Approval Code: PP260102.1015.B00002. New balance is USD20.50";
        // Different amounts and receivers, so only the SMS tier can match.
        var found = await Detect(
            Tx(0, 10m, Noon, receiverPhone: "0000000001", sms: sms1),
            Tx(0, 11m, Noon.AddHours(2), receiverPhone: "0000000002", sms: sms2));

        var d = Assert.Single(found);
        Assert.Equal(DuplicateDetectionMethod.SmsContent, d.DetectionMethod);
        Assert.InRange((double)d.SimilarityScore, 0.72, 1.0);
    }

    [Fact]
    public async Task Different_transactions_are_not_flagged()
    {
        var found = await Detect(
            Tx(0, 10m, Noon, receiverPhone: "0000000001"),
            Tx(0, 10m, Noon.AddDays(1), receiverPhone: "0000000001"),     // same amount, different day
            Tx(0, 10m, Noon.AddMinutes(1), receiverPhone: "0000000002"),  // different receiver
            Tx(0, 10m, Noon.AddMinutes(2), dir: TransactionDirection.In, receiverPhone: "0000000003"));
        Assert.Empty(found);
    }

    [Fact]
    public async Task Running_detection_twice_does_not_record_the_same_pair_again()
    {
        var db = TestDb.Create();
        var user = TestDb.AddUser(db, "dup.twice");
        db.Transactions.AddRange(Tx(user.Id, 10m, Noon), Tx(user.Id, 10m, Noon.AddMinutes(1)));
        await db.SaveChangesAsync();
        var svc = new DuplicateDetectionService(db);

        Assert.Single(await svc.DetectDuplicatesForUserAsync(user.Id, 1));
        Assert.Empty(await svc.DetectDuplicatesForUserAsync(user.Id, 1));
    }
}
