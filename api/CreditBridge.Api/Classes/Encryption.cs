using System.Security.Cryptography;
using System.Text;

namespace creditbridgebackend.Classes
{
    public class Encryption
    {
        public static string HashPassword(string password)
        {
            return BCrypt.Net.BCrypt.HashPassword(password);
        }

        public static bool VerifyPassword(string password, string hashedPassword)
        {
            // BCrypt hashes always start with "$2"
            if (hashedPassword.StartsWith("$2"))
            {
                return BCrypt.Net.BCrypt.Verify(password, hashedPassword);
            }

            // Legacy MD5 fallback for existing accounts
            return GetMD5(password) == hashedPassword;
        }

        public static bool IsLegacyHash(string hashedPassword)
        {
            return !hashedPassword.StartsWith("$2");
        }

        public static string GetMD5(string str)
        {
            using var md5 = MD5.Create();

            byte[] fromData = Encoding.UTF8.GetBytes(str);

            byte[] targetData = md5.ComputeHash(fromData);

            string byte2String = String.Empty;
            for (int i = 0; i < targetData.Length; i++)
            {
                byte2String += targetData[i].ToString("x2");
            }

            return byte2String;
        }
    }
}
