import 'package:venturex/data/city_market_data.dart';
import 'package:venturex/data/market_data.dart';

class CityFitSignal {
  const CityFitSignal({
    required this.city,
    required this.state,
    required this.score,
    required this.demand,
    required this.competitorCount,
    required this.ecosystem,
    required this.audienceFit,
    required this.talent,
    required this.reason,
    this.isSelected = false,
    this.hasBundledEvidence = true,
  });

  final String city;
  final String state;
  final double score;
  final int demand;
  final int competitorCount;
  final int ecosystem;
  final int audienceFit;
  final int talent;
  final String reason;
  final bool isSelected;
  final bool hasBundledEvidence;

  String get label => '$city, $state';
}

/// Deterministic area scoring from the bundled city and competitor snapshots.
class AreaFitEngine {
  AreaFitEngine._();

  static List<CityFitSignal> rankCities({
    required String category,
    required String targetAudience,
    String selectedCity = '',
  }) {
    final canonicalCategory = MarketData.canonicalCategory(category);
    final signals = [
      for (final city in CityMarketDataSet.cities)
        _score(city, canonicalCategory, targetAudience, selectedCity),
    ];
    signals.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore == 0 ? a.city.compareTo(b.city) : byScore;
    });
    return signals;
  }

  static CityFitSignal? scoreCity({
    required String city,
    required String category,
    required String targetAudience,
  }) {
    final trimmedCity = city.trim();
    if (trimmedCity.isEmpty) return null;
    final data = CityMarketDataSet.find(trimmedCity);
    final canonicalCategory = MarketData.canonicalCategory(category);
    if (data != null) {
      return _score(data, canonicalCategory, targetAudience, trimmedCity);
    }

    final baseline = CityMarketData(
      name: trimmedCity,
      state: 'Outside the bundled city list',
      populationBand: '1M–2M',
      adoptionBand: 'medium',
      incomeBand: 'mixed',
      ecosystemStrength: 50,
      talentAvailability: 50,
      ruralReach: 50,
      demandIndices: List<int>.filled(MarketData.categories.length, 50),
    );
    final signal = _score(
      baseline,
      canonicalCategory,
      targetAudience,
      trimmedCity,
    );
    return CityFitSignal(
      city: signal.city,
      state: signal.state,
      score: signal.score,
      demand: signal.demand,
      competitorCount: signal.competitorCount,
      ecosystem: signal.ecosystem,
      audienceFit: signal.audienceFit,
      talent: signal.talent,
      reason:
          'This city is not in the bundled dataset; a neutral starting estimate is shown.',
      isSelected: true,
      hasBundledEvidence: false,
    );
  }

  static CityFitSignal _score(
    CityMarketData city,
    String category,
    String targetAudience,
    String selectedCity,
  ) {
    final demand = city.demandIndex(category);
    final audienceFit = _audienceFit(city, category, targetAudience);
    final competitors = MarketData.competitors.where((competitor) =>
        MarketData.canonicalCategory(competitor.category) == category &&
        CityMarketDataSet.normalizeCity(competitor.city) ==
            CityMarketDataSet.normalizeCity(city.name));
    final competitorCount = competitors.length;
    final competitionRoom = (100 - competitorCount * 20).clamp(0, 100);

    // Demand leads; audience, local support, talent and competition adjust fit.
    final score = (0.50 * demand +
            0.20 * audienceFit +
            0.15 * city.ecosystemStrength +
            0.10 * city.talentAvailability +
            0.05 * competitionRoom)
        .clamp(0.0, 100.0)
        .toDouble();

    final reason = demand >= 80 && audienceFit >= 75
        ? 'Strong estimated demand and a good match for your audience.'
        : audienceFit >= 80
            ? 'The city profile is a strong match for your target audience.'
            : demand >= 80
                ? 'The city has a strong estimated demand for this category.'
                : city.ecosystemStrength >= 80
                    ? 'A strong startup and talent base may help you build and grow.'
                    : 'A balanced match across demand, audience and local support.';
    return CityFitSignal(
      city: city.name,
      state: city.state,
      score: score,
      demand: demand,
      competitorCount: competitorCount,
      ecosystem: city.ecosystemStrength,
      audienceFit: audienceFit,
      talent: city.talentAvailability,
      reason: reason,
      isSelected: selectedCity.isNotEmpty &&
          CityMarketDataSet.find(selectedCity)?.name == city.name,
    );
  }

  static int _audienceFit(
    CityMarketData city,
    String category,
    String audience,
  ) {
    final text = audience.toLowerCase();
    final agri = text.contains('farmer') ||
        text.contains('rural') ||
        text.contains('village') ||
        text.contains('agricultur');
    if (agri) {
      return (0.75 * city.ruralReach + 0.25 * city.demandIndex('AgriTech'))
          .round();
    }

    final students = text.contains('student') ||
        text.contains('college') ||
        text.contains('school') ||
        text.contains('learner');
    if (students) {
      return (0.45 * city.demandIndex('EdTech') +
              0.25 * city.internetScore +
              0.20 * city.talentAvailability +
              0.10 * city.populationScore)
          .round();
    }

    final business = text.contains('business') ||
        text.contains('enterprise') ||
        text.contains('merchant') ||
        text.contains('small business') ||
        text.contains('smb');
    if (business) {
      return (0.40 * city.demandIndex('SaaS/B2B') +
              0.25 * city.ecosystemStrength +
              0.20 * city.internetScore +
              0.15 * city.incomeScore)
          .round();
    }

    final commuter = text.contains('commut') ||
        text.contains('delivery') ||
        text.contains('driver') ||
        text.contains('travell') ||
        text.contains('urban');
    if (commuter) {
      return (0.35 * city.demandIndex('Travel/Mobility') +
              0.25 * city.populationScore +
              0.25 * city.internetScore +
              0.15 * city.incomeScore)
          .round();
    }

    final lowerIncome = text.contains('low income') ||
        text.contains('affordable') ||
        text.contains('budget');
    if (lowerIncome) {
      return (0.45 * (100 - city.incomeScore) +
              0.35 * city.demandIndex(category) +
              0.20 * city.ruralReach)
          .round();
    }

    return (0.45 * city.internetScore +
            0.25 * city.populationScore +
            0.15 * city.incomeScore +
            0.15 * city.demandIndex(category))
        .round();
  }
}
