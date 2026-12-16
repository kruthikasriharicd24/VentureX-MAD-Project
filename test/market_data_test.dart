import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/data/market_data.dart';

void main() {
  test('bundled market categories cover the requested sectors', () {
    expect(MarketData.version, isNotEmpty);
    expect(MarketData.categories, hasLength(13));
    expect(
      MarketData.categories.map((category) => category.name),
      containsAll([
        'EdTech',
        'FinTech',
        'HealthTech',
        'FoodTech',
        'E-commerce',
        'Travel/Mobility',
        'AgriTech',
        'SaaS/B2B',
        'Gaming',
        'Fashion/Retail',
        'Logistics',
        'Real estate',
        'Social/Creator',
      ]),
    );
    for (final category in MarketData.categories) {
      expect(category.painKeywords.length, inInclusiveRange(10, 15));
      expect(category.marketSizeIndex, inInclusiveRange(0, 100));
      expect(category.userBand, isNotEmpty);
      expect(category.monthlySpendBand, isNotEmpty);
      expect(category.growth, isIn(['rising', 'stable', 'falling']));
      expect(category.maturity, isNotEmpty);
      expect(category.fundingNeed, isNotEmpty);
    }
  });

  test('competitor snapshots are populated and belong to known categories', () {
    expect(MarketData.competitors.length, greaterThanOrEqualTo(60));
    expect(
      MarketData.competitors.map((company) => company.name).toSet().length,
      MarketData.competitors.length,
    );
    for (final company in MarketData.competitors) {
      expect(MarketData.category(company.category), isNotNull);
      expect(company.city, isNotEmpty);
      expect(company.foundedYear, inInclusiveRange(1990, 2026));
      expect(company.stage, isNotEmpty);
      expect(company.description, isNotEmpty);
    }
  });

  test('legacy category names map into the bundled taxonomy', () {
    expect(MarketData.canonicalCategory('Food Delivery'), 'FoodTech');
    expect(MarketData.canonicalCategory('SaaS'), 'SaaS/B2B');
    expect(MarketData.canonicalCategory('Mobility'), 'Travel/Mobility');
    expect(MarketData.category('Fashion'), isNotNull);
  });
}
