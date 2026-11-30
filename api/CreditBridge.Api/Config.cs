namespace creditbridgebackend
{
    public class Config
    {
        private static IConfiguration _configuration;

        public static void Configure(IConfiguration configuration)
        {
            _configuration = configuration;
        }

        public static IConfiguration Settings
        {
            get
            {
                return _configuration;
            }
        }

        public static string Value(string key)
        {
            return _configuration.GetValue<string>(key);
        }
    }
}
