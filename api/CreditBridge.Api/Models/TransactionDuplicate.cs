using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.Models
{
    /// <summary>
    /// Records a suspected or confirmed duplicate between two transactions.
    /// OriginalTransactionId is the "trusted" record; SuspectedDuplicateTransactionId is the one flagged.
    /// </summary>
    public class TransactionDuplicate
    {
        [Key]
        public int Id { get; set; }

        public int UserId { get; set; }
        public int OriginalTransactionId { get; set; }
        public int SuspectedDuplicateTransactionId { get; set; }

        /// <summary>0.0–1.0 confidence that these two records represent the same real transaction.</summary>
        public double SimilarityScore { get; set; }

        public DuplicateDetectionMethod DetectionMethod { get; set; }

        /// <summary>True once a human (or admin) has confirmed this is genuinely a duplicate.</summary>
        public bool IsConfirmedDuplicate { get; set; } = false;

        public bool IsReviewed { get; set; } = false;
        public int? ReviewedBy { get; set; }
        public DateTime? ReviewedAt { get; set; }

        public bool IsDeleted { get; set; } = false;
        public int UpdatedBy { get; set; } = 0;
        public DateTime CreatedDate { get; set; } = DateTime.Now;
        public DateTime UpdatedAt { get; set; } = DateTime.Now;

        public virtual User? User { get; set; }
        public virtual Transaction? OriginalTransaction { get; set; }
        public virtual Transaction? SuspectedDuplicateTransaction { get; set; }
    }
}
