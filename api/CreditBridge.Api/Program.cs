using creditbridgebackend;
using creditbridgebackend.Classes;
using creditbridgebackend.Jobs;
using creditbridgebackend.Models;
using creditbridgebackend.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using QuestPDF.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.IdentityModel.Tokens;
using System.Security.Claims;
using System.Text;

var builder = WebApplication.CreateBuilder(args);

// ---------------------------------------------------------------------------
// Configuration. Values come from appsettings*.json, overridden by environment
// variables (e.g. ConnectionStrings__DefaultConnection, JWT__Secret). See .env.example.
// ---------------------------------------------------------------------------
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection");
if (string.IsNullOrWhiteSpace(connectionString))
{
    throw new InvalidOperationException(
        "Missing database connection string. Set ConnectionStrings__DefaultConnection (see .env.example).");
}

var jwtSecret = builder.Configuration["JWT:Secret"];
if (string.IsNullOrWhiteSpace(jwtSecret) || jwtSecret.Length < 32)
{
    throw new InvalidOperationException(
        "JWT:Secret must be set and at least 32 characters long. Set JWT__Secret (see .env.example).");
}
if (!builder.Environment.IsDevelopment() &&
    (jwtSecret.StartsWith("dev-only", StringComparison.OrdinalIgnoreCase) || jwtSecret.Contains("CHANGE_ME", StringComparison.OrdinalIgnoreCase)))
{
    throw new InvalidOperationException(
        "JWT__Secret is still a placeholder. Generate a random one (e.g. `openssl rand -base64 48`) and set it in .env.");
}

// MySQL server version is configured rather than auto-detected, so the API can start
// (and fail with a clear error on first query) even if the database is still booting.
var mySqlVersion = new MySqlServerVersion(Version.Parse(builder.Configuration["MySql:ServerVersion"] ?? "8.0.36"));

builder.Services.AddControllers().AddJsonOptions(options => { options.JsonSerializerOptions.PropertyNamingPolicy = null; });

// Enable file uploads up to 10 MB (covers the 5 MB per-file guard in controllers)
builder.Services.Configure<Microsoft.AspNetCore.Http.Features.FormOptions>(options =>
{
    options.MultipartBodyLengthLimit = 10 * 1024 * 1024;
});

builder.Services.AddOpenApi();

// Rate limiting for unauthenticated auth endpoints (login, signup, password reset):
// a fixed window per client IP. Tune with RateLimiting__AuthPermitLimit / RateLimiting__AuthWindowSeconds.
builder.Services.AddRateLimiter(options =>
{
    var permitLimit = builder.Configuration.GetValue("RateLimiting:AuthPermitLimit", 10);
    var window = TimeSpan.FromSeconds(builder.Configuration.GetValue("RateLimiting:AuthWindowSeconds", 60));

    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddPolicy(RateLimitPolicies.Auth, httpContext =>
        System.Threading.RateLimiting.RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown",
            factory: _ => new System.Threading.RateLimiting.FixedWindowRateLimiterOptions
            {
                PermitLimit = permitLimit,
                Window = window,
                QueueLimit = 0
            }));
    options.OnRejected = async (context, token) =>
    {
        context.HttpContext.Response.Headers.RetryAfter = ((int)window.TotalSeconds).ToString();
        await context.HttpContext.Response.WriteAsJsonAsync(
            new { message = "Too many attempts. Please wait a minute and try again." }, token);
    };
});
builder.Services.AddMemoryCache();

builder.Services.AddDbContext<dbContext>(options =>
{
    options
        .UseLazyLoadingProxies()
        .UseMySql(connectionString, mySqlVersion);
}, ServiceLifetime.Transient);

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = builder.Configuration["JWT:ValidIssuer"],
            ValidAudience = builder.Configuration["JWT:ValidAudience"],
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(jwtSecret)
            ),

            NameClaimType = ClaimTypes.NameIdentifier,
            RoleClaimType = ClaimTypes.Role
        };

        options.Events = new JwtBearerEvents
        {
            OnTokenValidated = context =>
            {
                var cache = context.HttpContext.RequestServices.GetRequiredService<IMemoryCache>();
                var token = context.HttpContext.Request.Headers["Authorization"].ToString().Replace("Bearer ", "");
                if (cache.TryGetValue($"revoked:{token}", out _))
                {
                    context.Fail("Token has been revoked.");
                }
                return Task.CompletedTask;
            }
        };
    });

builder.Services.AddAuthorization(options =>
{
    foreach (var permission in Permissions.GetAllPermissions())
    {
        options.AddPolicy(permission, policy =>
            policy.RequireClaim("permission", permission));
    }
});

var MyAllowSpecificOrigins = "_myAllowSpecificOrigins";

// CORS origins: comma-separated CORS_ORIGINS env var, falling back to the plain-text `cors` file.
var corsOrigins = (builder.Configuration["CORS_ORIGINS"] ?? string.Empty)
    .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
if (corsOrigins.Length == 0)
{
    var corsFile = Path.Combine(builder.Environment.ContentRootPath, "cors");
    corsOrigins = File.Exists(corsFile)
        ? (await File.ReadAllLinesAsync(corsFile)).Select(l => l.Trim()).Where(l => l.Length > 0).ToArray()
        : new[] { "http://localhost:4200" };
}

builder.Services.AddCors(options => { options.AddPolicy(name: MyAllowSpecificOrigins, policy => { policy.WithOrigins(corsOrigins).AllowAnyHeader().AllowAnyMethod().AllowCredentials(); }); });

#region Background Services

builder.Services.AddSingleton<IHttpContextAccessor, HttpContextAccessor>();
builder.Services.AddSingleton<IMLCreditScoringService, MLCreditScoringService>();

builder.Services.AddScoped<ITransactionAnalysisService, TransactionAnalysisService>();
builder.Services.AddScoped<ICreditScoringService, CreditScoringService>();
builder.Services.AddScoped<IConsentManagementService, ConsentManagementService>();
builder.Services.AddScoped<ICreditReportService, CreditReportService>();
builder.Services.AddScoped<IDuplicateDetectionService, DuplicateDetectionService>();
builder.Services.AddScoped<IScoreExplanationService, ScoreExplanationService>();
builder.Services.AddScoped<IMockProviderService, MockProviderService>();

builder.Services.AddHostedService<CreditScoreRecalculationJob>();
builder.Services.AddHostedService<ConsentCleanupJob>();

#endregion

builder.Services.AddHealthChecks()
    .AddDbContextCheck<dbContext>("database");

QuestPDF.Settings.License = LicenseType.Community;

var port = int.TryParse(builder.Configuration["PORT"], out var p) ? p : 5017;
builder.WebHost.UseContentRoot(Directory.GetCurrentDirectory()).ConfigureKestrel(options => { options.ListenAnyIP(port); });

var app = builder.Build();

xzHttpContext.Configure(app.Services.GetRequiredService<IHttpContextAccessor>());
Config.Configure(app.Configuration);

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi(); // OpenAPI document at /openapi/v1.json
}

// Eagerly initialize the ML model so it trains at startup, not on the first request
_ = app.Services.GetRequiredService<IMLCreditScoringService>();

app.UseCors(MyAllowSpecificOrigins);
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapHealthChecks("/health");

var started = DateTime.Now;
Console.WriteLine("Migration Started");

using (var scope = app.Services.CreateScope())
{
    var services = scope.ServiceProvider;

    var context = services.GetRequiredService<dbContext>();
    await context.Database.MigrateAsync();
    Console.WriteLine("Migrated");

    await creditbridgebackend.Data.StartupSeeder.RunAsync(
        services, app.Configuration, services.GetRequiredService<ILoggerFactory>().CreateLogger("StartupSeeder"));
}

Console.WriteLine($"Duration : {(DateTime.Now - started).TotalSeconds} seconds");

app.Run();
