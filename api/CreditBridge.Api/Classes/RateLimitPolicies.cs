namespace creditbridgebackend.Classes
{
    /// <summary>Named rate-limiting policies (configured in Program.cs).</summary>
    public static class RateLimitPolicies
    {
        /// <summary>Per-IP fixed window for login, signup and password-reset endpoints.</summary>
        public const string Auth = "auth";
    }
}
