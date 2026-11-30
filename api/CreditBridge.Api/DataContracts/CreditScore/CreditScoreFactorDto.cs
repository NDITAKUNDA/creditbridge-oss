namespace creditbridgebackend.DataContracts.CreditScore
{
    public class CreditScoreFactorDto
    {
        public int Id { get; set; }
        public int CreditScoreId { get; set; }
        public required string FactorName { get; set; }
        public decimal Weight { get; set; }
        public decimal Value { get; set; }
        public string? Description { get; set; }

        public static CreditScoreFactorDto FromEntity(Models.CreditScoreFactor factor)
        {
            return new CreditScoreFactorDto
            {
                Id = factor.Id,
                CreditScoreId = factor.CreditScoreId,
                FactorName = factor.FactorName,
                Weight = factor.Weight,
                Value = factor.Value,
                Description = factor.Description
            };
        }
    }
}
