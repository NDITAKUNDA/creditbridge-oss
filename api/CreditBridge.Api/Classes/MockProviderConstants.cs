namespace creditbridgebackend.Classes
{
    public static class MockProviderConstants
    {
        public static readonly Dictionary<string, int> ProviderIds = new(StringComparer.OrdinalIgnoreCase)
        {
            { "EcoCash",  1 },
            { "OneMoney", 2 },
            { "Telecash", 3 },
            { "CABS",     4 }
        };

        public static readonly string[] CommonMerchants =
        {
            "OK Supermarket", "Pick n Pay", "TM Supermarkets", "Chicken Inn",
            "Nando's", "ZESA", "NetOne", "Econet", "City of Harare",
            "ZB Bank", "CBZ Bank", "Stanbic", "FBC Bank",
            "Edgars", "Truworths", "Game Stores", "Avondale Pharmacy"
        };

        public static readonly string[] FirstNames = 
            { "Tatenda", "Rudo", "Farai", "Chipo", "Tafadzwa", "Blessing", "Simba", "Nyasha", "Tendai", "Mavis" };

        public static readonly string[] LastNames =
            { "Moyo", "Ncube", "Dube", "Mhlanga", "Sibanda", "Mutasa", "Chirwa", "Zimba", "Banda", "Phiri" };
    }
}
