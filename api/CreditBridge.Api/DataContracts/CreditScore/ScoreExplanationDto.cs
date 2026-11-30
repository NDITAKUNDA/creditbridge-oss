namespace creditbridgebackend.DataContracts.CreditScore
{
    public class ScoreExplanationDto
    {
        /// <summary>e.g. "Your CreditBridge score is 612 — Good"</summary>
        public string Headline { get; set; } = string.Empty;

        /// <summary>Two-to-three sentence plain-English summary of the score.</summary>
        public string Summary { get; set; } = string.Empty;

        /// <summary>Ordered list of factor explanations, strongest first.</summary>
        public List<FactorExplanationDto> Factors { get; set; } = new();

        /// <summary>Up to three concrete, actionable next steps for the user.</summary>
        public List<string> TopActions { get; set; } = new();

        /// <summary>User-friendly tier label: Poor / Fair / Good / Very Good / Excellent.</summary>
        public string Tier { get; set; } = string.Empty;

        public int Score { get; set; }
        public DateTime CalculatedAt { get; set; }
    }

    public class FactorExplanationDto
    {
        /// <summary>Internal factor name used in the DB (e.g. "IncomeStability").</summary>
        public string FactorKey { get; set; } = string.Empty;

        /// <summary>Human-readable factor title (e.g. "Income Stability").</summary>
        public string Title { get; set; } = string.Empty;

        /// <summary>
        /// Plain-English narrative — what was observed and why it matters.
        /// Written to be understood by someone with no financial background.
        /// </summary>
        public string Narrative { get; set; } = string.Empty;

        /// <summary>The raw factor score (0–100).</summary>
        public decimal Score { get; set; }

        /// <summary>Factor weight as a percentage string, e.g. "25%".</summary>
        public string Weight { get; set; } = string.Empty;

        /// <summary>"positive", "neutral", or "negative" — for UI colour coding.</summary>
        public string Impact { get; set; } = string.Empty;

        /// <summary>One concrete action the user can take to improve this specific factor.</summary>
        public string ActionTip { get; set; } = string.Empty;
    }
}
