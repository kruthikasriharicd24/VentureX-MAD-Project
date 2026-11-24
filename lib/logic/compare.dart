import 'package:venturex/data/models.dart';

/// Pure, deterministic presentation math for the side-by-side comparison.
///
/// Keeping this out of the widget means the overlaid radar chart is covered by
/// a fast unit test and the same normalisation is reused by exports.
class VxCompare {
  VxCompare._();

  static const List<String> radarLabels = <String>[
    'Demand',
    'Gap',
    'Competition',
    'Feasibility',
  ];

  /// Converts an evaluation into a higher-is-better radar profile.
  ///
  /// Competition saturation is inverted so a larger polygon always means a
  /// stronger opportunity, matching the verdict logic.
  static List<double> radarValues(EvaluationEntity entity) => <double>[
        entity.marketDemand.clamp(0, 100),
        entity.painPointGap.clamp(0, 100),
        (100 - entity.competitionSaturation).clamp(0, 100),
        entity.feasibility.clamp(0, 100),
      ];

  static List<List<double>> radarSeries(
    EvaluationEntity first,
    EvaluationEntity second,
  ) =>
      <List<double>>[
        radarValues(first),
        radarValues(second),
      ];

  /// Returns the index of the stronger evaluation, or -1 on a tie.
  static int leader(EvaluationEntity first, EvaluationEntity second) {
    if (first.viabilityScore > second.viabilityScore) return 0;
    if (second.viabilityScore > first.viabilityScore) return 1;
    return -1;
  }
}
