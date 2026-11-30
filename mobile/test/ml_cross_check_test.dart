import 'package:creditbridge/models/ml_cross_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses the API cross-check response (PascalCase)', () {
    final c = MlCrossCheck.fromJson({
      'UserId': 5,
      'RuleBasedScore': 220,
      'MlCrossCheckScore': 316,
      'DifferencePoints': 96,
      'Model': {'MeanAbsoluteError': 17.45, 'RSquared': 0.9601},
    });
    expect(c.ruleBasedScore, 220);
    expect(c.mlScore, 316);
    expect(c.differencePoints, 96);
    expect(c.modelMaePoints, closeTo(17.45, 1e-9));
    expect(c.agrees, isFalse);
  });

  test('treats differences within 50 points as agreement', () {
    const close = MlCrossCheck(ruleBasedScore: 710, mlScore: 708, differencePoints: -2, modelMaePoints: 17, modelRSquared: 0.96);
    const edge = MlCrossCheck(ruleBasedScore: 500, mlScore: 450, differencePoints: -50, modelMaePoints: 17, modelRSquared: 0.96);
    expect(close.agrees, isTrue);
    expect(edge.agrees, isTrue);
  });

  test('tolerates a missing model block', () {
    final c = MlCrossCheck.fromJson({'RuleBasedScore': 1, 'MlCrossCheckScore': 2, 'DifferencePoints': 1});
    expect(c.modelMaePoints, 0);
  });
}
