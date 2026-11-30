namespace creditbridgebackend.DataContracts.Currency
{
    public class CurrencyDto
    {
        public int Id { get; set; }
        public required string Name { get; set; }
        public required string Code { get; set; }
        public DateTime CreatedDate { get; set; }
        public DateTime UpdatedAt { get; set; }

        public static CurrencyDto FromEntity(Models.Currency currency)
        {
            return new CurrencyDto
            {
                Id = currency.Id,
                Name = currency.Name,
                Code = currency.Code,
                CreatedDate = currency.CreatedDate,
                UpdatedAt = currency.UpdatedAt
            };
        }
    }
}
