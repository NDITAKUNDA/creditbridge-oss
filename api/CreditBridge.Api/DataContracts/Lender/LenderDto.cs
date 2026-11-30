namespace creditbridgebackend.DataContracts.Lender
{
    public class LenderDto
    {
        public int Id { get; set; }
        public required string Name { get; set; }
        public required string RegistrationNumber { get; set; }
        public required string ContactEmail { get; set; }
        public string? ContactPhone { get; set; }
        public string? Address { get; set; }
        public bool IsVerified { get; set; }
        public bool IsActive { get; set; }
        public DateTime CreatedDate { get; set; }
        public DateTime UpdatedAt { get; set; }

        public static LenderDto FromEntity(Models.Lender lender)
        {
            return new LenderDto
            {
                Id = lender.Id,
                Name = lender.Name,
                RegistrationNumber = lender.RegistrationNumber,
                ContactEmail = lender.ContactEmail,
                ContactPhone = lender.ContactPhone,
                Address = lender.Address,
                IsVerified = lender.IsVerified,
                IsActive = lender.IsActive,
                CreatedDate = lender.CreatedDate,
                UpdatedAt = lender.UpdatedAt
            };
        }
    }
}
