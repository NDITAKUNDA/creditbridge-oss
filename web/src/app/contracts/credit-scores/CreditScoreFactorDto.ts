export interface CreditScoreFactorDto {
    Id: number;
    CreditScoreId: number;
    FactorName: string;
    Weight: number;
    Value: number;
    Description: string | null;
}
