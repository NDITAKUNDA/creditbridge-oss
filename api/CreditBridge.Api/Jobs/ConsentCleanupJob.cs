using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace creditbridgebackend.Jobs
{
    public class ConsentCleanupJob : IHostedService, IDisposable
    {
        private readonly IServiceScopeFactory scopeFactory;
        private readonly ILogger<ConsentCleanupJob> logger;
        private Timer? timer;

        public ConsentCleanupJob(IServiceScopeFactory _scopeFactory, ILogger<ConsentCleanupJob> _logger)
        {
            scopeFactory = _scopeFactory;
            logger = _logger;
        }

        public Task StartAsync(CancellationToken cancellationToken)
        {
            logger.LogInformation("Consent Cleanup Job started. Runs daily.");
            timer = new Timer(ExecuteJob, null, TimeSpan.FromMinutes(2), TimeSpan.FromDays(1));
            return Task.CompletedTask;
        }

        private async void ExecuteJob(object? state)
        {
            logger.LogInformation("Consent Cleanup Job executing...");

            try
            {
                using var scope = scopeFactory.CreateScope();
                var db = scope.ServiceProvider.GetRequiredService<dbContext>();

                var expiredConsents = await db.UserConsents
                    .Where(c => c.IsActive && c.ExpiresAt <= DateTime.Now && c.RevokedAt == null)
                    .ToListAsync();

                if (expiredConsents.Count == 0)
                {
                    logger.LogInformation("No expired consents to clean up.");
                    return;
                }

                foreach (var consent in expiredConsents)
                {
                    consent.IsActive = false;
                }

                await db.SaveChangesAsync();
                logger.LogInformation("Consent Cleanup completed. Deactivated {Count} expired consents.", expiredConsents.Count);
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Consent Cleanup Job encountered an error.");
            }
        }

        public Task StopAsync(CancellationToken cancellationToken)
        {
            logger.LogInformation("Consent Cleanup Job stopping.");
            timer?.Change(Timeout.Infinite, 0);
            return Task.CompletedTask;
        }

        public void Dispose()
        {
            timer?.Dispose();
        }
    }
}
