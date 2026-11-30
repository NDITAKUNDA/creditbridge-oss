using Microsoft.AspNetCore.Mvc;
using System.Reflection;

namespace creditbridgebackend.Controllers
{
    [ApiController]
    [Route("api")]
    public class ApiInfoController : ControllerBase
    {
        [HttpGet("info")]
        public ActionResult GetInfo()
        {
            var assembly = Assembly.GetExecutingAssembly();
            return Ok(new
            {
                Name = "CreditBridge API",
                Description = "Alternative credit scoring system for Zimbabwe's unbanked population",
                Version = assembly.GetName().Version?.ToString() ?? "1.0.0",
                Environment = Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Production",
                ServerTime = DateTime.UtcNow
            });
        }
    }
}
