import { UserDto } from '../users/UserDto';
import { CreditScoreFactorDto } from './CreditScoreFactorDto';

export interface CreditScoreDto {
    Id: number;
    UserId: number;
    Score: number;
    CalculatedAt: string;
    ExpiresAt: string;
    Version: number;
    IsActive: boolean;
    CreatedDate: string;
    UpdatedAt: string;
    User: UserDto | null;
    CreditScoreFactors: CreditScoreFactorDto[];
}
