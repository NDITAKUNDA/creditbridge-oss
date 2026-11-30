export interface FinancialHealthSummaryDto {
    OverallHealth: string;
    AverageBalance: number;
    ZeroBalanceEvents: number;
    HighestSingleTransaction: number;
    LowestBalance: number;
}