using creditbridgebackend.DataContracts.MockProvider;

namespace creditbridgebackend.Services
{
    public interface IMockProviderService
    {
        /// <summary>Simulate a polling call to a provider's transaction API for a date range.</summary>
        Task<MockProviderPollResponse> PollTransactionsAsync(string provider, DateTime from, DateTime to, int count = 20);

        /// <summary>Simulate a single incoming webhook event from a provider.</summary>
        MockProviderWebhookPayload GenerateWebhookEvent(string provider);

        /// <summary>
        /// Compare the mock provider feed against a user's stored transactions and return the diff.
        /// </summary>
        Task<ReconciliationResultDto> ReconcileAsync(int userId, string provider, DateTime from, DateTime to);

        /// <summary>
        /// Pull mock transactions from a provider and import them into the user's transaction history.
        /// Runs duplicate detection before inserting.
        /// </summary>
        Task<IngestResultDto> IngestMockTransactionsAsync(int userId, string provider, DateTime from, DateTime to, int importedBy);
    }
}
