namespace creditbridgebackend.DataContracts.TransactionDuplicate
{
    public class TransactionDuplicateDto
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public int OriginalTransactionId { get; set; }
        public int SuspectedDuplicateTransactionId { get; set; }
        public double SimilarityScore { get; set; }
        public string DetectionMethod { get; set; } = string.Empty;
        public bool IsConfirmedDuplicate { get; set; }
        public bool IsReviewed { get; set; }
        public int? ReviewedBy { get; set; }
        public DateTime? ReviewedAt { get; set; }
        public DateTime CreatedDate { get; set; }
        public decimal? OriginalAmount { get; set; }
        public DateTime? OriginalDate { get; set; }
        public decimal? SuspectedAmount { get; set; }
        public DateTime? SuspectedDate { get; set; }

        public static TransactionDuplicateDto FromEntity(Models.TransactionDuplicate d) => new()
        {
            Id = d.Id,
            UserId = d.UserId,
            OriginalTransactionId = d.OriginalTransactionId,
            SuspectedDuplicateTransactionId = d.SuspectedDuplicateTransactionId,
            SimilarityScore = d.SimilarityScore,
            DetectionMethod = d.DetectionMethod.ToString(),
            IsConfirmedDuplicate = d.IsConfirmedDuplicate,
            IsReviewed = d.IsReviewed,
            ReviewedBy = d.ReviewedBy,
            ReviewedAt = d.ReviewedAt,
            CreatedDate = d.CreatedDate,
            OriginalAmount = d.OriginalTransaction?.Amount,
            OriginalDate = d.OriginalTransaction?.Date,
            SuspectedAmount = d.SuspectedDuplicateTransaction?.Amount,
            SuspectedDate = d.SuspectedDuplicateTransaction?.Date
        };
    }
}
