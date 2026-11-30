namespace creditbridgebackend.DataContracts.CreditScore
{
    public class ManipulateCreditScoreFactor
    {
        public int Id { get; set; }
        public required string FactorName { get; set; }
        public decimal Weight { get; set; }
        public decimal Value { get; set; }
        public string? Description { get; set; }
    }
}
