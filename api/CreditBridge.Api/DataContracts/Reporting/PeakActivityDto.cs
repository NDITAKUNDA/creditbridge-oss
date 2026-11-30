namespace creditbridgebackend.DataContracts.Reporting
{
    public class PeakActivityDto
    {
        public string PeakDayOfWeek { get; set; } = string.Empty;
        public int PeakHourOfDay { get; set; }
        public double WeekendTransactionRatio { get; set; }
        public double EveningTransactionRatio { get; set; }
    }
}
