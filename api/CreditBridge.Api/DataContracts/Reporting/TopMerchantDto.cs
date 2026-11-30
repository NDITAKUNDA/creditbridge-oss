namespace creditbridgebackend.DataContracts.Reporting
{
    public class TopMerchantDto
    {
        public string MerchantName { get; set; } = string.Empty;
        public decimal TotalSpent { get; set; }
        public int TransactionCount { get; set; }
    }
}
