using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace creditbridgebackend.Migrations
{
    /// <inheritdoc />
    public partial class UpdatedEndUserRoles : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.UpdateData(
                 table: "Roles",
                 keyColumn: "Id",
                 keyValue: 3,
                 column: "Permissions",
                 value: "Transactions.View,Transactions.Create,CreditScores.View,CreditApplications.View,CreditApplications.Create,Consent.View,Consent.Create,Consent.Delete,CreditScores.View,Currencies.View,Providers.View,CreditScores.View,CreditScores.Create,CreditScores.Edit,CreditApplications.View,CreditApplications.Create,Consent.View,Consent.Create,Consent.Delete");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.UpdateData(
                 table: "Roles",
                 keyColumn: "Id",
                 keyValue: 3,
                 column: "Permissions",
                 value: "Transactions.View,Transactions.Create,CreditScores.View,CreditApplications.View,CreditApplications.Create,Consent.View,Consent.Create,Consent.Delete");
        }
    }
}
