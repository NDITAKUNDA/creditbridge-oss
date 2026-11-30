import { LenderTypeEligibility } from "./LenderTypeEligibility";

export interface LoanEligibilityDto {
    UserId: number;
    CreditScore: number;
    ScoreTier: string;
    IsEligible: boolean;
    EstimatedMaxLoanAmount: number;
    Currency: string;
    LenderOptions: LenderTypeEligibility[];
    EligibilitySummary: string;
    GeneratedAt: string;
}
