import { UserDto } from '../users/UserDto';
import { LenderDto } from '../lenders/LenderDto';

export interface UserConsentDto {
    Id: number;
    UserId: number;
    LenderId: number;
    ConsentType: string;
    GrantedAt: string;
    ExpiresAt: string;
    RevokedAt: string | null;
    IsActive: boolean;
    User: UserDto | null;
    Lender: LenderDto | null;
}
