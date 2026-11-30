namespace creditbridgebackend.DataContracts.Admin
{
    public class DashboardDto
    {
        public int TotalUsers { get; set; }
        public int ActiveUsers { get; set; }
        public int TotalScoresGenerated { get; set; }
        public int ActiveLenders { get; set; }
        public int TotalApplications { get; set; }
        public int PendingApplications { get; set; }
        public int ApprovedApplications { get; set; }
        public int RejectedApplications { get; set; }
        public int ActiveConsents { get; set; }
        public double AverageCreditScore { get; set; }
    }
}
