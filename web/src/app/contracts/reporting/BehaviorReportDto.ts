import { FinancialHealthSummaryDto } from "./FinancialHealthSummaryDto";
import { MonthlyTrendDto } from "./MonthlyTrendDto";
import { PeakActivityDto } from "./PeakActivityDto";
import { SpendingBreakdownDto } from "./SpendingBreakdownDto";
import { TopMerchantDto } from "./TopMerchantDto";

export interface BehaviorReportDto {
    UserId: number;
    SpendingBreakdown: SpendingBreakdownDto;
    MonthlyTrends: MonthlyTrendDto[];
    TopMerchants: TopMerchantDto[];
    PeakActivity: PeakActivityDto;
    HealthSummary: FinancialHealthSummaryDto;
    GeneratedAt: string;
}
