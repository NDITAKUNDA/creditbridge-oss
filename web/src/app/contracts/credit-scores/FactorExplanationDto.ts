export interface FactorExplanationDto {
    FactorKey: string;
    Title: string;
    Narrative: string;
    Score: number;
    Weight: string;
    /** "positive" | "neutral" | "negative" */
    Impact: string;
    ActionTip: string;
}