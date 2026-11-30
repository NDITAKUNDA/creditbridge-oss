using creditbridgebackend.Models;
using Microsoft.EntityFrameworkCore;

namespace CreditBridge.Api.Tests;

/// <summary>Creates an isolated in-memory database with the seeded roles, admin, currency and providers.</summary>
internal static class TestDb
{
    public static dbContext Create()
    {
        var options = new DbContextOptionsBuilder<dbContext>()
            .UseInMemoryDatabase($"creditbridge-tests-{Guid.NewGuid()}")
            .UseLazyLoadingProxies()
            .Options;
        var db = new dbContext(options);
        db.Database.EnsureCreated();
        return db;
    }

    public static User AddUser(dbContext db, string userName, int roleId = 3)
    {
        var user = new User
        {
            RoleId = roleId,
            FirstName = "Test",
            LastName = userName,
            UserName = userName,
            Password = "$2a$11$placeholder-not-a-real-bcrypt-hash-used-only-in-tests",
            Phone = "0000000000"
        };
        db.Users.Add(user);
        db.SaveChanges();
        return user;
    }
}
