import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/data/city_market_data.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/area_fit.dart';

void main() {
  test('bundled city profiles cover 30 cities and all market categories', () {
    expect(CityMarketDataSet.cities, hasLength(30));
    for (final city in CityMarketDataSet.cities) {
      expect(city.state, isNotEmpty);
      expect(city.populationBand, isNotEmpty);
      expect(city.adoptionBand, isNotEmpty);
      expect(city.incomeBand, isNotEmpty);
      expect(city.ecosystemStrength, inInclusiveRange(0, 100));
      expect(city.talentAvailability, inInclusiveRange(0, 100));
      expect(city.demandIndices, hasLength(13));
      for (final index in city.demandIndices) {
        expect(index, inInclusiveRange(0, 100));
        expect(index % 5, 0);
      }
    }
  });

  test('audience and category produce different city recommendations', () {
    final ruralAgri = AreaFitEngine.rankCities(
      category: 'AgriTech',
      targetAudience: 'Rural farmers',
    );
    final metroFood = AreaFitEngine.rankCities(
      category: 'FoodTech',
      targetAudience: 'Urban commuters ordering meals',
    );

    expect(ruralAgri, hasLength(30));
    expect(metroFood, hasLength(30));
    expect(ruralAgri.first.city, isNot(metroFood.first.city));
    expect(ruralAgri.first.demand, greaterThanOrEqualTo(90));
    expect(metroFood.first.demand, greaterThanOrEqualTo(90));
    expect(ruralAgri.first.reason, isNotEmpty);
    expect(metroFood.first.reason, isNotEmpty);
  });

  test('a supported optional city is scored and legacy aliases resolve', () {
    final selected = AreaFitEngine.scoreCity(
      city: 'Bangalore',
      category: 'SaaS',
      targetAudience: 'Small businesses',
    );

    expect(CityMarketDataSet.find('Bangalore')?.name, 'Bengaluru');
    expect(selected, isNotNull);
    expect(selected!.isSelected, isTrue);
    expect(selected.score, inInclusiveRange(0, 100));
    final customCity = AreaFitEngine.scoreCity(
      city: 'Unknown Town',
      category: 'EdTech',
      targetAudience: 'Students',
    );
    expect(customCity, isNotNull);
    expect(customCity!.hasBundledEvidence, isFalse);
    expect(customCity.reason, contains('neutral starting estimate'));
  });

  test('selected city survives evaluation entity serialization', () {
    final entity = EvaluationEntity(
      userId: 7,
      ideaName: 'Local tutor',
      category: 'EdTech',
      problemStatement: 'Affordable exam help',
      targetAudience: 'Students',
      revenueModel: 'Subscription',
      budget: 100000,
      teamSize: 2,
      selectedCity: 'Pune',
      marketDemand: 60,
      painPointGap: 60,
      competitionSaturation: 40,
      feasibility: 70,
      viabilityScore: 60,
      verdict: 'Test',
      recommendations: '',
      competitors: '',
      painPoints: '',
      createdAt: 1,
    );

    expect(EvaluationEntity.fromMap(entity.toMap()).selectedCity, 'Pune');
  });
}
