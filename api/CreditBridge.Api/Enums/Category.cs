namespace creditbridgebackend.Enums
{
    public enum Category
    {
        Unknown = 0,
        Income = 1,          // Salary, received money, refunds
        Transfers = 2,       // P2P sends/receives
        Utilities = 3,       // ZESA, ZINWA, TelOne
        AirtimeAndData = 4,  // Econet, NetOne, Telecel
        Transport = 5,       // ZUPCO, fuel, kombi payments
        FoodAndGroceries = 6,
        Shopping = 7,        // Retail / merchants
        Financial = 8,       // Bank transfers, cash-in/out
        FeesAndCharges = 9,  // EcoCash fees, bank charges, levy
        Health = 10,
        Education = 11,
        Entertainment = 12,
        Savings = 13,
        Other = 14
    }
}
