import { UserDto } from '../users/UserDto';
import { LenderDto } from '../lenders/LenderDto';
import { CreditScoreDto } from '../credit-scores/CreditScoreDto';
import { CurrencyDto } from '../currencies/CurrencyDto';

export interface CreditApplicationDto {
    Id: number;
    UserId: number;
    LenderId: number;
    CreditScoreId: number | null;
    RequestedAmount: number;
    CurrencyId: number;
    Status: string;
    DecisionNotes: string | null;
    DecisionDate: string | null;
    CreatedDate: string;
    UpdatedAt: string;
    User: UserDto | null;
    Lender: LenderDto | null;
    CreditScore: CreditScoreDto | null;
    Currency: CurrencyDto | null;
}
