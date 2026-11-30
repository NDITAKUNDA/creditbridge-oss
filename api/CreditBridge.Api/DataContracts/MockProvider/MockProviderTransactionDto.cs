namespace creditbridgebackend.DataContracts.MockProvider
{
    /// <summary>Simulates a transaction payload that a real mobile-money provider would deliver via webhook or polling API.</summary>
    public class MockProviderTransactionDto
    {
        public string ExternalTransactionId { get; set; } = string.Empty;
        public string Provider { get; set; } = string.Empty;
        public string Direction { get; set; } = string.Empty;   // "In" | "Out"
        public decimal Amount { get; set; }
        public string Currency { get; set; } = "USD";
        public decimal BalanceAfter { get; set; }
        public DateTime Timestamp { get; set; }
        public string? ReceiverPhone { get; set; }
        public string? ReceiverName { get; set; }
        public string? MerchantName { get; set; }
        public string? ReferenceNumber { get; set; }
        public string? RawSmsBody { get; set; }
        public string TransactionType { get; set; } = string.Empty;
    }

    public class MockProviderWebhookPayload
    {
        public string Provider { get; set; } = string.Empty;
        public string EventType { get; set; } = "transaction.created";
        public DateTime DeliveredAt { get; set; } = DateTime.UtcNow;
        public MockProviderTransactionDto Data { get; set; } = new();
    }

    public class MockProviderPollResponse
    {
        public string Provider { get; set; } = string.Empty;
        public DateTime PollFrom { get; set; }
        public DateTime PollTo { get; set; }
        public int TotalCount { get; set; }
        public List<MockProviderTransactionDto> Transactions { get; set; } = new();
    }

    public class ReconciliationResultDto
    {
        public int UserId { get; set; }
        public string Provider { get; set; } = string.Empty;
        public int MockTransactionCount { get; set; }
        public int ExistingTransactionCount { get; set; }

        /// <summary>Transactions in the mock feed that are NOT in the user's stored records.</summary>
        public List<MockProviderTransactionDto> Missing { get; set; } = new();

        /// <summary>Stored transactions that appear potentially duplicated in the mock feed.</summary>
        public List<MockProviderTransactionDto> PotentialDuplicates { get; set; } = new();

        public DateTime ReconciledAt { get; set; } = DateTime.UtcNow;
    }

    public class IngestResultDto
    {
        public int UserId { get; set; }
        public string Provider { get; set; } = string.Empty;
        public int Imported { get; set; }
        public int Skipped { get; set; }
        public int DuplicatesFlagged { get; set; }
        public List<string> Messages { get; set; } = new();
    }
}
