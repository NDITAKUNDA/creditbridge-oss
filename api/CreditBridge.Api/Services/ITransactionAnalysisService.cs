using creditbridgebackend.Classes;
using creditbridgebackend.Enums;
using creditbridgebackend.Models;

namespace creditbridgebackend.Services
{
    public interface ITransactionAnalysisService
    {
        Task<UserFinancialFeatures> ExtractFeaturesAsync(int userId);
        Category CategorizeTransaction(Transaction transaction);
    }
}
