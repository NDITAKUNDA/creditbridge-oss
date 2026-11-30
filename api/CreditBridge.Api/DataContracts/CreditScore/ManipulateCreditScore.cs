namespace creditbridgebackend.DataContracts.CreditScore
{
    public class ManipulateCreditScore
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int Score { get; set; }
        public DateTime CalculatedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
        public int Version { get; set; }
        public bool IsActive { get; set; } = true;
        public List<ManipulateCreditScoreFactor> Factors { get; set; } = new();
    }
}
