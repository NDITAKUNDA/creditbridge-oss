export interface RiskProfileDto {
    UserId: number;
    FullName: string;
    CreditScore: number;
    /** "Low" | "Low-Medium" | "Medium" | "High" | "Very High" */
    RiskBand: string;
    RepaymentLikelihood: string;
    EstimatedMonthlyIncome: number;
    AverageMonthlyExpenditure: number;
    DisposableIncome: number;
    SavingsRate: number;
    OverdraftEvents: number;
    RapidSpendingEvents: number;
    HasGamblingActivity: boolean;
    DuplicateFlagCount: number;
    /** "High" | "Medium" | "Low" */
    TransactionConsistency: string;
    TransactionsPerWeek: number;
    KeyRiskFlags: string[];
    PositiveSignals: string[];
    GeneratedAt: string;
}
