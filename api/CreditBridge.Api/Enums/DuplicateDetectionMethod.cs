namespace creditbridgebackend.Enums
{
    public enum DuplicateDetectionMethod
    {
        /// <summary>Same ExternalTransactionId — highest confidence.</summary>
        ExternalId = 0,

        /// <summary>Identical amount + direction + receiver within a 5-minute window.</summary>
        ExactMetadata = 1,

        /// <summary>High cosine / Jaccard similarity on the normalised RawMessage.</summary>
        SmsContent = 2,

        /// <summary>Same amount + receiver on the same calendar day.</summary>
        AmountAndReceiver = 3,

        /// <summary>Flagged manually by an admin or reviewer.</summary>
        ManualFlag = 4
    }
}
