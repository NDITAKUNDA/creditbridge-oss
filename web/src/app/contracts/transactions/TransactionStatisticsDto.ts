export interface MonthlySummaryDto {
    Month: string;
    Income: number;
    Expenses: number;
    TransactionCount: number;
}

export interface CategoryBreakdownDto {
    Category: string;
    TotalAmount: number;
    Count: number;
    Percentage: number;
}

export interface TransactionStatisticsDto {
    TotalIncome: number;
    TotalExpenses: number;
    NetFlow: number;
    TotalTransactions: number;
    AvgTransactionAmount: number;
    MonthlyTrend: MonthlySummaryDto[];
    CategoryBreakdown: CategoryBreakdownDto[];
}
