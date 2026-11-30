import { FactorExplanationDto } from "./FactorExplanationDto";

export interface ScoreExplanationDto {
    Headline: string;
    Summary: string;
    Factors: FactorExplanationDto[];
    TopActions: string[];
    Tier: string;
    Score: number;
    CalculatedAt: string;
}
