namespace creditbridgebackend.Services
{
    public interface ICreditReportService
    {
        Task<byte[]> GenerateReportAsync(int userId);
    }
}
