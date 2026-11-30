using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace creditbridgebackend.Migrations
{
    /// <inheritdoc />
    public partial class DefaultProviders : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.InsertData(
                table: "Providers",
                columns: new[] { "Id", "Color", "Country", "CreatedDate", "Icon", "IsActive", "IsDeleted", "Name", "SmsPattern", "TransactionCodePattern", "Type", "UpdatedAt", "UpdatedBy" },
                values: new object[,]
                {
                    { 1, "Green", "Zimbabwe", new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(6413), null, true, false, "Ecocash", null, null, 1, new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(6416), 1 },
                    { 2, "Orange", "Zimbabwe", new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(7601), null, true, false, "OneMoney", null, null, 1, new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(7601), 1 },
                    { 3, "Yellow", "Zimbabwe", new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(7603), null, true, false, "Telecash", null, null, 1, new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(7604), 1 },
                    { 4, "Blue", "Zimbabwe", new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(7605), null, true, false, "CABS", null, null, 1, new DateTime(2026, 2, 28, 11, 44, 37, 502, DateTimeKind.Local).AddTicks(7605), 1 }
                });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DeleteData(
                table: "Providers",
                keyColumn: "Id",
                keyValue: 1);

            migrationBuilder.DeleteData(
                table: "Providers",
                keyColumn: "Id",
                keyValue: 2);

            migrationBuilder.DeleteData(
                table: "Providers",
                keyColumn: "Id",
                keyValue: 3);

            migrationBuilder.DeleteData(
                table: "Providers",
                keyColumn: "Id",
                keyValue: 4);
        }
    }
}
