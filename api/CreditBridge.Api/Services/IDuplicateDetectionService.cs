using creditbridgebackend.Models;

namespace creditbridgebackend.Services
{
    public interface IDuplicateDetectionService
    {
        Task<List<TransactionDuplicate>> DetectDuplicatesForUserAsync(int userId, int detectedBy);
        Task<TransactionDuplicate?> CheckSingleTransactionAsync(Transaction incoming, int detectedBy);
        Task<TransactionDuplicate> ManualFlagAsync(int originalId, int suspectedId, int flaggedBy);
        Task<TransactionDuplicate> ReviewDuplicateAsync(int duplicateId, bool isConfirmed, int reviewedBy);
        Task<List<TransactionDuplicate>> GetDuplicatesForUserAsync(int userId);
    }
}
