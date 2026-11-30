namespace creditbridgebackend.Enums
{
    public enum MerchantCategoryCode
    {
        Unknown = 0,

        // Utilities
        Electricity = 1000,      // ZESA
        Water = 1001,            // ZINWA, city councils
        Telecommunications = 1002, // TelOne, Econet, NetOne
        InternetServices = 1003,

        // Financial services
        Bank = 2000,
        MobileMoney = 2001,
        CashInOut = 2002,
        Fees = 2003,

        // Retail & commerce
        GroceryStores = 3000,
        Supermarkets = 3001,
        ClothingStores = 3002,
        HardwareStores = 3003,
        FuelStations = 3004,
        Pharmacies = 3005,

        // Food & hospitality
        Restaurants = 4000,
        FastFood = 4001,
        Cafes = 4002,
        BarsAndLounges = 4003,
        Hotels = 4004,

        // Transport
        Transport = 5000,
        Fuel = 5001,
        RideServices = 5002,
        Parking = 5003,

        // Education & health
        Education = 6000,
        Schools = 6001,
        Universities = 6002,
        MedicalServices = 6003,
        PharmaciesMedical = 6004,

        // Entertainment
        Entertainment = 7000,
        SportsAndRecreation = 7001,
        StreamingServices = 7002,
        EventsAndTickets = 7003,

        // Government & public services
        GovernmentServices = 8000,
        Taxes = 8001,
        Fines = 8002,

        // Misc
        Charity = 9000,
        Subscription = 9001,
        Other = 9999
    }
}
