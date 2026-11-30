namespace creditbridgebackend.Classes
{
    public static class Permissions
    {
        public static List<string> GetAllPermissions()
        {
            return new List<string>
            {
                // Users
                "Users.View",
                "Users.Create",
                "Users.Edit",
                "Users.Delete",

                // Roles
                "Roles.View",
                "Roles.Create",
                "Roles.Edit",
                "Roles.Delete",

                // Currencies
                "Currencies.View",
                "Currencies.Create",
                "Currencies.Edit",
                "Currencies.Delete",

                // Providers
                "Providers.View",
                "Providers.Create",
                "Providers.Edit",
                "Providers.Delete",

                // Transactions
                "Transactions.View",
                "Transactions.Create",
                "Transactions.Edit",
                "Transactions.Delete",

                // Settings
                "Settings.AppSetting",
                "Settings.Roles",

                // CreditScores
                "CreditScores.View",
                "CreditScores.Create",
                "CreditScores.Edit",
                "CreditScores.Delete",

                // Lenders
                "Lenders.View",
                "Lenders.Create",
                "Lenders.Edit",
                "Lenders.Delete",

                // CreditApplications
                "CreditApplications.View",
                "CreditApplications.Create",
                "CreditApplications.Edit",
                "CreditApplications.Delete",

                // AuditLogs
                "AuditLogs.View",

                // Consent
                "Consent.View",
                "Consent.Create",
                "Consent.Delete",

                // Duplicate Detection
                "DuplicateDetection.View",
                "DuplicateDetection.Scan",

                // Reporting (enhanced)
                "Reporting.View",
            };
        }
    }
}
