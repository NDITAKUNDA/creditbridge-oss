import { CategorySpendDto } from "./CategorySpendDto";

export interface SpendingBreakdownDto {
    TotalIncome: number;
    TotalExpenditure: number;
    NetSavings: number;
    ByCategory: CategorySpendDto[];
}