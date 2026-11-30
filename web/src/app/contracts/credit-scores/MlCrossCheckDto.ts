/** Held-out evaluation of the ML.NET cross-check model (GET /credit-scores/model-info). */
export interface ModelEvaluationDto {
  Trainer: string;
  Seed: number;
  TrainingRows: number;
  TestRows: number;
  MeanAbsoluteError: number;
  RootMeanSquaredError: number;
  RSquared: number;
  MaePercentOfScale: number;
  PercentWithin50Points: number;
  LabelSource: string;
  Caveat: string;
}

/** Rule-based score vs. ML prediction for a user (GET /credit-scores/{userId}/ml-crosscheck). */
export interface MlCrossCheckDto {
  UserId: number;
  RuleBasedScore: number;
  MlCrossCheckScore: number;
  DifferencePoints: number;
  DifferencePercentOfScale: number;
  Agreement: string;
  Note: string;
  Model: ModelEvaluationDto;
}
