import 'package:venturex/data/market_data.dart';

/// Approximate city profile for offline educational comparisons.
///
/// Population bands use Census of India 2011 urban agglomeration tables as a
/// broad anchor. Adoption bands are informed by TRAI subscription reports;
/// income, ecosystem, talent and demand indices are rounded proxy estimates,
/// not official city-level measurements.
class CityMarketData {
  const CityMarketData({
    required this.name,
    required this.state,
    required this.populationBand,
    required this.adoptionBand,
    required this.incomeBand,
    required this.ecosystemStrength,
    required this.talentAvailability,
    required this.ruralReach,
    required this.demandIndices,
  });

  final String name;
  final String state;
  final String populationBand;
  final String adoptionBand;
  final String incomeBand;
  final int ecosystemStrength;
  final int talentAvailability;
  final int ruralReach;

  /// Values follow [MarketData.categories] order; rounded to the nearest 5.
  final List<int> demandIndices;

  int get internetScore => switch (adoptionBand) {
        'high' => 85,
        'medium-high' => 70,
        'medium' => 55,
        'low-medium' => 40,
        _ => 30,
      };

  int get populationScore => switch (populationBand) {
        '10M+' => 90,
        '5M–10M' => 80,
        '2M–5M' => 70,
        '1M–2M' => 55,
        _ => 40,
      };

  int get incomeScore => switch (incomeBand) {
        'high' => 85,
        'upper-middle' => 70,
        'mixed' => 55,
        'lower-middle' => 40,
        _ => 30,
      };

  int demandIndex(String category) {
    final canonical = MarketData.canonicalCategory(category);
    final index =
        MarketData.categories.indexWhere((item) => item.name == canonical);
    if (index < 0 || index >= demandIndices.length) return 50;
    return demandIndices[index];
  }
}

class CityMarketDataSet {
  CityMarketDataSet._();

  static const String version = '2026.1';

  /// Category order: EdTech, FinTech, HealthTech, FoodTech, E-commerce,
  /// Travel/Mobility, AgriTech, SaaS/B2B, Gaming, Fashion/Retail, Logistics,
  /// Real estate, Social/Creator.
  ///
  /// Source note: population bands broadly follow 2011 Census urban
  /// agglomeration classes; adoption uses national/regional TRAI patterns.
  /// Ecosystem, talent, income and per-category demand are rounded estimates
  /// informed by public DPIIT/Startup India and industry summaries. They are
  /// directional educational indices, not measured market statistics.
  static const List<CityMarketData> cities = [
    CityMarketData(
      name: 'Bengaluru',
      state: 'Karnataka',
      populationBand: '5M–10M',
      adoptionBand: 'high',
      incomeBand: 'high',
      ecosystemStrength: 95,
      talentAvailability: 95,
      ruralReach: 40,
      demandIndices: [90, 90, 85, 90, 90, 85, 55, 95, 85, 90, 85, 80, 90],
    ),
    CityMarketData(
      name: 'Mumbai',
      state: 'Maharashtra',
      populationBand: '10M+',
      adoptionBand: 'high',
      incomeBand: 'high',
      ecosystemStrength: 95,
      talentAvailability: 90,
      ruralReach: 35,
      demandIndices: [85, 95, 90, 95, 95, 90, 50, 90, 85, 95, 90, 95, 90],
    ),
    CityMarketData(
      name: 'Delhi',
      state: 'Delhi',
      populationBand: '10M+',
      adoptionBand: 'high',
      incomeBand: 'high',
      ecosystemStrength: 95,
      talentAvailability: 90,
      ruralReach: 45,
      demandIndices: [85, 95, 90, 95, 95, 90, 60, 90, 85, 90, 95, 95, 90],
    ),
    CityMarketData(
      name: 'Gurugram',
      state: 'Haryana',
      populationBand: '2M–5M',
      adoptionBand: 'high',
      incomeBand: 'high',
      ecosystemStrength: 90,
      talentAvailability: 90,
      ruralReach: 45,
      demandIndices: [80, 95, 85, 90, 90, 85, 55, 95, 80, 90, 90, 95, 85],
    ),
    CityMarketData(
      name: 'Noida',
      state: 'Uttar Pradesh',
      populationBand: '2M–5M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 85,
      talentAvailability: 85,
      ruralReach: 50,
      demandIndices: [85, 85, 80, 85, 85, 80, 60, 90, 80, 85, 85, 85, 80],
    ),
    CityMarketData(
      name: 'Hyderabad',
      state: 'Telangana',
      populationBand: '5M–10M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 90,
      talentAvailability: 90,
      ruralReach: 55,
      demandIndices: [85, 90, 85, 90, 85, 85, 65, 90, 85, 85, 85, 85, 85],
    ),
    CityMarketData(
      name: 'Chennai',
      state: 'Tamil Nadu',
      populationBand: '5M–10M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 85,
      talentAvailability: 90,
      ruralReach: 60,
      demandIndices: [85, 85, 85, 90, 85, 85, 70, 90, 80, 85, 90, 80, 80],
    ),
    CityMarketData(
      name: 'Pune',
      state: 'Maharashtra',
      populationBand: '5M–10M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 85,
      talentAvailability: 90,
      ruralReach: 55,
      demandIndices: [90, 85, 85, 85, 85, 85, 70, 90, 80, 85, 85, 80, 80],
    ),
    CityMarketData(
      name: 'Kolkata',
      state: 'West Bengal',
      populationBand: '10M+',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 75,
      talentAvailability: 75,
      ruralReach: 65,
      demandIndices: [80, 75, 80, 85, 80, 80, 70, 75, 75, 80, 75, 80, 80],
    ),
    CityMarketData(
      name: 'Ahmedabad',
      state: 'Gujarat',
      populationBand: '5M–10M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 80,
      talentAvailability: 75,
      ruralReach: 70,
      demandIndices: [80, 85, 80, 85, 85, 80, 75, 80, 75, 85, 80, 85, 75],
    ),
    CityMarketData(
      name: 'Jaipur',
      state: 'Rajasthan',
      populationBand: '2M–5M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 70,
      talentAvailability: 65,
      ruralReach: 75,
      demandIndices: [80, 75, 75, 80, 80, 80, 75, 70, 75, 85, 75, 80, 75],
    ),
    CityMarketData(
      name: 'Kochi',
      state: 'Kerala',
      populationBand: '1M–2M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 70,
      talentAvailability: 70,
      ruralReach: 75,
      demandIndices: [80, 75, 85, 80, 80, 80, 75, 70, 70, 80, 75, 75, 75],
    ),
    CityMarketData(
      name: 'Indore',
      state: 'Madhya Pradesh',
      populationBand: '2M–5M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 70,
      talentAvailability: 65,
      ruralReach: 80,
      demandIndices: [80, 75, 75, 80, 80, 75, 80, 70, 75, 80, 75, 75, 70],
    ),
    CityMarketData(
      name: 'Lucknow',
      state: 'Uttar Pradesh',
      populationBand: '2M–5M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 65,
      talentAvailability: 60,
      ruralReach: 80,
      demandIndices: [85, 75, 80, 80, 80, 75, 80, 65, 75, 80, 75, 80, 75],
    ),
    CityMarketData(
      name: 'Chandigarh',
      state: 'Chandigarh',
      populationBand: '1M–2M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 70,
      talentAvailability: 75,
      ruralReach: 65,
      demandIndices: [85, 80, 80, 80, 80, 80, 70, 75, 75, 80, 75, 80, 75],
    ),
    CityMarketData(
      name: 'Bhubaneswar',
      state: 'Odisha',
      populationBand: '1M–2M',
      adoptionBand: 'medium-high',
      incomeBand: 'lower-middle',
      ecosystemStrength: 65,
      talentAvailability: 65,
      ruralReach: 85,
      demandIndices: [80, 70, 75, 75, 70, 70, 85, 65, 70, 70, 70, 70, 70],
    ),
    CityMarketData(
      name: 'Coimbatore',
      state: 'Tamil Nadu',
      populationBand: '1M–2M',
      adoptionBand: 'medium-high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 65,
      talentAvailability: 70,
      ruralReach: 85,
      demandIndices: [80, 75, 75, 80, 75, 70, 90, 70, 70, 80, 75, 70, 65],
    ),
    CityMarketData(
      name: 'Nagpur',
      state: 'Maharashtra',
      populationBand: '2M–5M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 60,
      talentAvailability: 60,
      ruralReach: 85,
      demandIndices: [75, 70, 75, 75, 75, 75, 85, 60, 70, 75, 80, 75, 65],
    ),
    CityMarketData(
      name: 'Surat',
      state: 'Gujarat',
      populationBand: '5M–10M',
      adoptionBand: 'medium-high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 65,
      talentAvailability: 60,
      ruralReach: 80,
      demandIndices: [75, 75, 75, 80, 85, 75, 80, 65, 75, 90, 80, 80, 70],
    ),
    CityMarketData(
      name: 'Vadodara',
      state: 'Gujarat',
      populationBand: '1M–2M',
      adoptionBand: 'medium-high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 60,
      talentAvailability: 60,
      ruralReach: 80,
      demandIndices: [75, 75, 75, 75, 80, 70, 80, 65, 70, 85, 75, 75, 65],
    ),
    CityMarketData(
      name: 'Visakhapatnam',
      state: 'Andhra Pradesh',
      populationBand: '2M–5M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 65,
      talentAvailability: 60,
      ruralReach: 85,
      demandIndices: [75, 70, 75, 80, 75, 75, 85, 60, 70, 75, 80, 75, 65],
    ),
    CityMarketData(
      name: 'Patna',
      state: 'Bihar',
      populationBand: '2M–5M',
      adoptionBand: 'medium',
      incomeBand: 'low',
      ecosystemStrength: 55,
      talentAvailability: 50,
      ruralReach: 95,
      demandIndices: [75, 65, 70, 70, 65, 65, 95, 55, 65, 65, 65, 70, 60],
    ),
    CityMarketData(
      name: 'Guwahati',
      state: 'Assam',
      populationBand: '1M–2M',
      adoptionBand: 'medium',
      incomeBand: 'lower-middle',
      ecosystemStrength: 55,
      talentAvailability: 55,
      ruralReach: 95,
      demandIndices: [70, 65, 70, 70, 65, 65, 90, 55, 65, 65, 70, 65, 60],
    ),
    CityMarketData(
      name: 'Ranchi',
      state: 'Jharkhand',
      populationBand: '1M–2M',
      adoptionBand: 'medium',
      incomeBand: 'lower-middle',
      ecosystemStrength: 50,
      talentAvailability: 50,
      ruralReach: 95,
      demandIndices: [70, 60, 65, 65, 60, 60, 95, 50, 60, 60, 65, 60, 55],
    ),
    CityMarketData(
      name: 'Dehradun',
      state: 'Uttarakhand',
      populationBand: '1M–2M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 55,
      talentAvailability: 55,
      ruralReach: 85,
      demandIndices: [75, 65, 75, 70, 70, 75, 80, 55, 65, 70, 65, 70, 65],
    ),
    CityMarketData(
      name: 'Mysuru',
      state: 'Karnataka',
      populationBand: '1M–2M',
      adoptionBand: 'medium-high',
      incomeBand: 'mixed',
      ecosystemStrength: 60,
      talentAvailability: 65,
      ruralReach: 85,
      demandIndices: [75, 70, 75, 70, 70, 70, 85, 60, 65, 70, 70, 65, 60],
    ),
    CityMarketData(
      name: 'Thiruvananthapuram',
      state: 'Kerala',
      populationBand: '1M–2M',
      adoptionBand: 'high',
      incomeBand: 'upper-middle',
      ecosystemStrength: 65,
      talentAvailability: 70,
      ruralReach: 85,
      demandIndices: [80, 75, 80, 75, 75, 75, 80, 70, 65, 70, 70, 70, 65],
    ),
    CityMarketData(
      name: 'Varanasi',
      state: 'Uttar Pradesh',
      populationBand: '1M–2M',
      adoptionBand: 'medium',
      incomeBand: 'low',
      ecosystemStrength: 50,
      talentAvailability: 50,
      ruralReach: 95,
      demandIndices: [75, 60, 70, 70, 65, 65, 95, 50, 60, 65, 60, 65, 60],
    ),
    CityMarketData(
      name: 'Jodhpur',
      state: 'Rajasthan',
      populationBand: '1M–2M',
      adoptionBand: 'medium',
      incomeBand: 'lower-middle',
      ecosystemStrength: 50,
      talentAvailability: 50,
      ruralReach: 90,
      demandIndices: [70, 60, 65, 65, 60, 65, 90, 50, 60, 65, 60, 60, 55],
    ),
    CityMarketData(
      name: 'Agra',
      state: 'Uttar Pradesh',
      populationBand: '1M–2M',
      adoptionBand: 'medium',
      incomeBand: 'lower-middle',
      ecosystemStrength: 45,
      talentAvailability: 45,
      ruralReach: 90,
      demandIndices: [70, 60, 65, 65, 60, 70, 90, 45, 60, 65, 60, 65, 55],
    ),
  ];

  static CityMarketData? find(String value) {
    final normalized = _normalizeCity(value);
    if (normalized.isEmpty) return null;
    final alias = switch (normalized) {
      'bangalore' => 'bengaluru',
      'bombay' => 'mumbai',
      'madras' => 'chennai',
      'calcutta' => 'kolkata',
      'gurgaon' => 'gurugram',
      'new delhi' => 'delhi',
      'trivandrum' => 'thiruvananthapuram',
      'vizag' => 'visakhapatnam',
      _ => normalized,
    };
    for (final city in cities) {
      if (_normalizeCity(city.name) == alias) return city;
    }
    return null;
  }

  static String normalizeCity(String value) => _normalizeCity(value);

  static String _normalizeCity(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}
