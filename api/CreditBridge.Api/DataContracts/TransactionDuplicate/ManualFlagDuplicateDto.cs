namespace creditbridgebackend.DataContracts.TransactionDuplicate
{
    public class ManualFlagDuplicateDto
    {
        public int OriginalTransactionId { get; set; }
        public int SuspectedDuplicateTransactionId { get; set; }
    }
}
