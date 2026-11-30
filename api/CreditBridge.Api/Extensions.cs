namespace creditbridgebackend
{
    public static class Extensions
    {
        public static bool IsPrimitive(this Type t)
        {
            return t.IsPrimitive || t == typeof(decimal) || t == typeof(string) || t == typeof(DateTime);
        }
    }
}
