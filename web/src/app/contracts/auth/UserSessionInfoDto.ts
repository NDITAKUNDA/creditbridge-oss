export class UserSessionInfoDto {
    public Id: number;
    public FullName: string;
    public UserName: string;
    public Email: string;
    public Permissions: string;
    public Token: string;

    private static roleKey = "creditbridge";
    private static tokenKey = "authToken";

    constructor(
        Id: number,
        FullName: string,
        UserName: string,
        Email: string,
        Permissions: string,
        Token: string,
    ) {
        this.Id = Id;
        this.FullName = FullName;
        this.UserName = UserName;
        this.Email = Email;
        this.Permissions = Permissions;
        this.Token = Token;
    }

    public static PersistData(data: UserSessionInfoDto) {
        localStorage.setItem(UserSessionInfoDto.roleKey, JSON.stringify(data));
        localStorage.setItem(UserSessionInfoDto.tokenKey, data.Token);
    }

    public static ClearData() {
        localStorage.removeItem(UserSessionInfoDto.roleKey);
        localStorage.removeItem(UserSessionInfoDto.tokenKey);
    }

    public static RetrieveData(): UserSessionInfoDto | null {
        try {
            const stored = localStorage.getItem(UserSessionInfoDto.roleKey);
            if (!stored) return null;

            const parsed = JSON.parse(stored);
            if (parsed && typeof parsed === 'object') {
                return new UserSessionInfoDto(
                    parsed.Id,
                    parsed.FullName,
                    parsed.UserName,
                    parsed.Email,
                    parsed.Permissions,
                    parsed.Token
                );
            }

            return null;
        } catch {
            return null;
        }
    }
}