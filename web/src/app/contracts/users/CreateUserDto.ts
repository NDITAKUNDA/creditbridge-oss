export interface CreateUserDto {
    RoleId: number;
    FirstName: string;
    LastName: string;
    UserName: string;
    Email: string | null;
    Password: string;
    Phone: string;
    DateofBirth: string;
    Province: string | null;
    District: string | null;
    OccupationCategory: number;
    PrimaryMobilePlatform: number;
    YearsUsing: number;
}
