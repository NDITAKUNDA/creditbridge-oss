namespace creditbridgebackend.DataContracts.CreditScore
{
    public class CreditScoreInsightsDto
    {
        public int CurrentScore { get; set; }
        public string Tier { get; set; } = default!;
        public double Percentile { get; set; }
        public int? PreviousScore { get; set; }
        public int ScoreChange { get; set; }
        public string TrendDirection { get; set; } = default!;
        public List<string> Tips { get; set; } = new();
        public string? StrongestFactor { get; set; }
        public string? WeakestFactor { get; set; }
    }
}
