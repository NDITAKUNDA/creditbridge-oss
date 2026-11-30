using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Jobs
{
    public class CreditScoreRecalculationJob : IHostedService, IDisposable
    {
        private readonly IServiceScopeFactory scopeFactory;
        private readonly ILogger<CreditScoreRecalculationJob> logger;
        private Timer? timer;

        public CreditScoreRecalculationJob(IServiceScopeFactory _scopeFactory, ILogger<CreditScoreRecalculationJob> _logger)
        {
            scopeFactory = _scopeFactory;
            logger = _logger;
        }

        public Task StartAsync(CancellationToken cancellationToken)
        {
            logger.LogInformation("Credit Score Recalculation Job started. Runs weekly.");
            timer = new Timer(ExecuteJob, null, TimeSpan.FromMinutes(5), TimeSpan.FromDays(7));
            return Task.CompletedTask;
        }

        private async void ExecuteJob(object? state)
        {
            logger.LogInformation("Credit Score Recalculation Job executing...");

            try
            {
                using var scope = scopeFactory.CreateScope();
                var db = scope.ServiceProvider.GetRequiredService<dbContext>();
                var scoringService = scope.ServiceProvider.GetRequiredService<ICreditScoringService>();

                var userIds = await db.Users
                    .Where(u => !u.IsDeleted && u.IsActive)
                    .Where(u => db.Transactions.Any(t => t.UserId == u.Id && !t.IsDeleted))
                    .Select(u => u.Id)
                    .ToListAsync();

                logger.LogInformation("Found {Count} users with transactions for score recalculation.", userIds.Count);

                int success = 0;
                int failed = 0;

                foreach (var userId in userIds)
                {
                    try
                    {
                        await scoringService.CalculateScoreAsync(userId, 1); // system user id = 1
                        success++;
                    }
                    catch (Exception ex)
                    {
                        failed++;
                        logger.LogError(ex, "Failed to recalculate credit score for UserId {UserId}.", userId);
                    }
                }

                logger.LogInformation("Credit Score Recalculation completed. Success: {Success}, Failed: {Failed}.", success, failed);
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Credit Score Recalculation Job encountered an error.");
            }
        }

        public Task StopAsync(CancellationToken cancellationToken)
        {
            logger.LogInformation("Credit Score Recalculation Job stopping.");
            timer?.Change(Timeout.Infinite, 0);
            return Task.CompletedTask;
        }

        public void Dispose()
        {
            timer?.Dispose();
        }
    }
}
