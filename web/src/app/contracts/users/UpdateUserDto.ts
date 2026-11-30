export interface UpdateUserDto {
    Id: number;
    RoleId: number;
    FirstName: string;
    LastName: string;
    Email: string | null;
    Password: string | null;
    Phone: string;
    DateofBirth: string;
    Province: string | null;
    District: string | null;
    OccupationCategory: number;
    PrimaryMobilePlatform: number;
    YearsUsing: number;
    IsActive: boolean;
    IsLocked: boolean;
}
