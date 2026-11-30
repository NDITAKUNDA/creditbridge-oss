using creditbridgebackend.Enums;
using System.ComponentModel.DataAnnotations;

namespace creditbridgebackend.DataContracts.Provider
{
    public class ProviderDto
    {
        [Key]
        public int Id { get; set; }
        public required string Name { get; set; }
        public required string Type { get; set; }
        public required string Country { get; set; }
        public string? SmsPattern { get; set; }
        public string? TransactionCodePattern { get; set; }
        public string? Icon { get; set; }
        public required string Color { get; set; }
        public bool IsActive { get; set; }
        public DateTime CreatedDate { get; set; }
        public DateTime UpdatedAt { get; set; }

        public static ProviderDto FromEntity(Models.Provider provider)
        {
            return new ProviderDto
            {
                Id = provider.Id,
                Name = provider.Name,
                Type = provider.Type.ToString(),
                Country = provider.Country,
                SmsPattern = provider.SmsPattern,
                TransactionCodePattern = provider.TransactionCodePattern,
                Icon = provider.Icon,
                Color = provider.Color,
                IsActive = provider.IsActive,
                CreatedDate = provider.CreatedDate,
                UpdatedAt = provider.UpdatedAt,
            };
        }
    }
}
