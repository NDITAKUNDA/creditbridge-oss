export interface LenderTypeEligibility {
    LenderType: string;
    IsEligible: boolean;
    EstimatedLimit: number;
    InterestRangeHint: string;
    Notes: string;
}