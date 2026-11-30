export interface CreditScoreInsightsDto {
    CurrentScore: number;
    Tier: string;
    Percentile: number;
    PreviousScore: number | null;
    ScoreChange: number;
    TrendDirection: string;
    Tips: string[];
    StrongestFactor: string | null;
    WeakestFactor: string | null;
}
