using creditbridgebackend.DataContracts.User;

namespace creditbridgebackend.DataContracts.CreditScore
{
    public class CreditScoreDto
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int Score { get; set; }
        public DateTime CalculatedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
        public int Version { get; set; }
        public bool IsActive { get; set; }
        public DateTime CreatedDate { get; set; }
        public DateTime UpdatedAt { get; set; }

        public UserDto? User { get; set; }
        public List<CreditScoreFactorDto> CreditScoreFactors { get; set; } = new();

        public static CreditScoreDto FromEntity(Models.CreditScore creditScore)
        {
            return new CreditScoreDto
            {
                Id = creditScore.Id,
                UserId = creditScore.UserId,
                Score = creditScore.Score,
                CalculatedAt = creditScore.CalculatedAt,
                ExpiresAt = creditScore.ExpiresAt,
                Version = creditScore.Version,
                IsActive = creditScore.IsActive,
                CreatedDate = creditScore.CreatedDate,
                UpdatedAt = creditScore.UpdatedAt,
                User = creditScore.User != null ? UserDto.FromEntity(creditScore.User) : null,
                CreditScoreFactors = creditScore.CreditScoreFactors?.Select(CreditScoreFactorDto.FromEntity).ToList() ?? new()
            };
        }
    }
}
