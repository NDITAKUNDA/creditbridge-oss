using creditbridgebackend.DataContracts.CreditScore;
using creditbridgebackend.DataContracts.Currency;
using creditbridgebackend.DataContracts.Lender;
using creditbridgebackend.DataContracts.User;

namespace creditbridgebackend.DataContracts.CreditApplication
{
    public class CreditApplicationDto
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int LenderId { get; set; }
        public int? CreditScoreId { get; set; }
        public decimal RequestedAmount { get; set; }
        public int CurrencyId { get; set; }
        public required string Status { get; set; }
        public string? DecisionNotes { get; set; }
        public DateTime? DecisionDate { get; set; }
        public DateTime CreatedDate { get; set; }
        public DateTime UpdatedAt { get; set; }

        public UserDto? User { get; set; }
        public LenderDto? Lender { get; set; }
        public CreditScoreDto? CreditScore { get; set; }
        public CurrencyDto? Currency { get; set; }

        public static CreditApplicationDto FromEntity(Models.CreditApplication app)
        {
            return new CreditApplicationDto
            {
                Id = app.Id,
                UserId = app.UserId,
                LenderId = app.LenderId,
                CreditScoreId = app.CreditScoreId,
                RequestedAmount = app.RequestedAmount,
                CurrencyId = app.CurrencyId,
                Status = app.Status.ToString(),
                DecisionNotes = app.DecisionNotes,
                DecisionDate = app.DecisionDate,
                CreatedDate = app.CreatedDate,
                UpdatedAt = app.UpdatedAt,
                User = app.User != null ? UserDto.FromEntity(app.User) : null,
                Lender = app.Lender != null ? LenderDto.FromEntity(app.Lender) : null,
                CreditScore = app.CreditScore != null ? CreditScoreDto.FromEntity(app.CreditScore) : null,
                Currency = app.Currency != null ? CurrencyDto.FromEntity(app.Currency) : null
            };
        }
    }
}
