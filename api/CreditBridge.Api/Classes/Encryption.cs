namespace creditbridgebackend.Classes
{
    public class Encryption
    {
        public static string HashPassword(string password)
        {
            return BCrypt.Net.BCrypt.HashPassword(password);
        }

        /// <summary>
        /// Verifies a password against a bcrypt hash. Non-bcrypt (legacy) hashes never verify;
        /// the startup seeder replaces the legacy seeded admin hash with a bcrypt one.
        /// </summary>
        public static bool VerifyPassword(string password, string hashedPassword)
        {
            if (string.IsNullOrEmpty(hashedPassword) || IsLegacyHash(hashedPassword))
            {
                return false;
            }

            return BCrypt.Net.BCrypt.Verify(password, hashedPassword);
        }

        public static bool IsLegacyHash(string hashedPassword)
        {
            // BCrypt hashes always start with "$2"
            return !hashedPassword.StartsWith("$2");
        }
    }
}
