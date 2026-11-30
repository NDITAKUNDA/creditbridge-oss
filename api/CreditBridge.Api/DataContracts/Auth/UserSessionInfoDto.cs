namespace creditbridgebackend.DataContracts.Auth
{
    public class UserSessionInfoDto
    {
        public int Id { get; set; }
        public required string FullName { get; set; }
        public required string UserName { get; set; }
        public required string Phone { get; set; }
        public required string Permissions { get; set; }
        public required string Token { get; set; }
    }
}
