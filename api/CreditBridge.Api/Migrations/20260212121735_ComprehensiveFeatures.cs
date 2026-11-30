using System;
using Microsoft.EntityFrameworkCore.Metadata;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace creditbridgebackend.Migrations
{
    /// <inheritdoc />
    public partial class ComprehensiveFeatures : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "LenderUsers",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("MySql:ValueGenerationStrategy", MySqlValueGenerationStrategy.IdentityColumn),
                    LenderId = table.Column<int>(type: "int", nullable: false),
                    UserId = table.Column<int>(type: "int", nullable: false),
                    AssignedAt = table.Column<DateTime>(type: "datetime(6)", nullable: false),
                    IsActive = table.Column<bool>(type: "tinyint(1)", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LenderUsers", x => x.Id);
                    table.ForeignKey(
                        name: "FK_LenderUsers_Lenders_LenderId",
                        column: x => x.LenderId,
                        principalTable: "Lenders",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_LenderUsers_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                })
                .Annotation("MySql:CharSet", "utf8mb4");

            migrationBuilder.CreateTable(
                name: "Notifications",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("MySql:ValueGenerationStrategy", MySqlValueGenerationStrategy.IdentityColumn),
                    UserId = table.Column<int>(type: "int", nullable: false),
                    Type = table.Column<int>(type: "int", nullable: false),
                    Title = table.Column<string>(type: "longtext", nullable: false)
                        .Annotation("MySql:CharSet", "utf8mb4"),
                    Message = table.Column<string>(type: "longtext", nullable: false)
                        .Annotation("MySql:CharSet", "utf8mb4"),
                    IsRead = table.Column<bool>(type: "tinyint(1)", nullable: false),
                    ReadAt = table.Column<DateTime>(type: "datetime(6)", nullable: true),
                    CreatedDate = table.Column<DateTime>(type: "datetime(6)", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Notifications", x => x.Id);
                    table.ForeignKey(
                        name: "FK_Notifications_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                })
                .Annotation("MySql:CharSet", "utf8mb4");

            migrationBuilder.UpdateData(
                table: "Currencies",
                keyColumn: "Id",
                keyValue: 1,
                columns: new[] { "CreatedDate", "UpdatedAt" },
                values: new object[] { new DateTime(2026, 2, 12, 14, 17, 34, 235, DateTimeKind.Local).AddTicks(3329), new DateTime(2026, 2, 12, 14, 17, 34, 235, DateTimeKind.Local).AddTicks(3346) });

            migrationBuilder.UpdateData(
                table: "Users",
                keyColumn: "Id",
                keyValue: 1,
                columns: new[] { "CreatedDate", "LastLogin", "UpdatedAt" },
                values: new object[] { new DateTime(2026, 2, 12, 14, 17, 34, 234, DateTimeKind.Local).AddTicks(2922), new DateTime(2026, 2, 12, 14, 17, 34, 234, DateTimeKind.Local).AddTicks(2900), new DateTime(2026, 2, 12, 14, 17, 34, 234, DateTimeKind.Local).AddTicks(2923) });

            migrationBuilder.CreateIndex(
                name: "IX_LenderUsers_LenderId",
                table: "LenderUsers",
                column: "LenderId");

            migrationBuilder.CreateIndex(
                name: "IX_LenderUsers_UserId",
                table: "LenderUsers",
                column: "UserId");

            migrationBuilder.CreateIndex(
                name: "IX_Notifications_UserId",
                table: "Notifications",
                column: "UserId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "LenderUsers");

            migrationBuilder.DropTable(
                name: "Notifications");

            migrationBuilder.UpdateData(
                table: "Currencies",
                keyColumn: "Id",
                keyValue: 1,
                columns: new[] { "CreatedDate", "UpdatedAt" },
                values: new object[] { new DateTime(2026, 2, 9, 11, 38, 39, 399, DateTimeKind.Local).AddTicks(3172), new DateTime(2026, 2, 9, 11, 38, 39, 399, DateTimeKind.Local).AddTicks(3175) });

            migrationBuilder.UpdateData(
                table: "Users",
                keyColumn: "Id",
                keyValue: 1,
                columns: new[] { "CreatedDate", "LastLogin", "UpdatedAt" },
                values: new object[] { new DateTime(2026, 2, 9, 11, 38, 39, 398, DateTimeKind.Local).AddTicks(9062), new DateTime(2026, 2, 9, 11, 38, 39, 398, DateTimeKind.Local).AddTicks(9059), new DateTime(2026, 2, 9, 11, 38, 39, 398, DateTimeKind.Local).AddTicks(9063) });
        }
    }
}
