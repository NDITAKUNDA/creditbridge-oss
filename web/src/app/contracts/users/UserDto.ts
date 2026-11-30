import { RoleDto } from '../shared/RoleDto';

export interface UserDto {
    Id: number;
    RoleId: number;
    FirstName: string;
    LastName: string;
    UserName: string;
    Email: string | null;
    Phone: string;
    DateofBirth: string | null;
    Province: string | null;
    District: string | null;
    OccupationCategory: number;
    PrimaryMobilePlatform: number;
    YearsUsing: number;
    LastLogin: string;
    IsActive: boolean;
    IsLocked: boolean;
    /** 0 = Unverified, 1 = Pending, 2 = Verified, 3 = Rejected */
    KycStatus: number;
    ProfileImagePath: string | null;
    IdDocumentPath: string | null;
    CreatedDate: string;
    UpdatedAt: string;
    Role: RoleDto | null;
}
