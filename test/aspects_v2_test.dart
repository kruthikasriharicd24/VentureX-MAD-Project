import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/aspects.dart';

void main() {
  group('Eight-aspect stemmed extractor', () {
    test('core remains six aspects while v2 exposes eight', () {
      expect(AspectExtractor.core.length, 6);
      expect(AspectExtractor.all.length, 8);
      expect(AspectExtractor.all, contains('features'));
      expect(AspectExtractor.all, contains('performance'));
    });

    test('inflected mentions match stemmed lexicons', () {
      expect(AspectExtractor.matchesToken('price', 'prices'), isTrue);
      expect(AspectExtractor.matchesToken('performance', 'slowly'), isTrue);
      expect(AspectExtractor.matchesToken('features', 'integrations'), isTrue);
    });

    test('extraction finds new aspects', () {
      final aspects = AspectExtractor.extract(
        'Missing features and slow performance ruin the experience',
      );
      expect(aspects, contains('features'));
      expect(aspects, contains('performance'));
    });

    test('core extraction keeps the original six-aspect contract', () {
      final aspects = AspectExtractor.extractCore(
        'Missing features and expensive pricing',
      );
      expect(aspects, contains('price'));
      expect(aspects, isNot(contains('features')));
    });

    test('per-sentence aspect sentiment is local and negative', () {
      final values = AspectExtractor.sentenceSentiment(
        'Pricing is fair. Support was unhelpful and ignored my ticket.',
      );
      expect(values['support'], lessThan(0));
    });

    test('labels are presentation-ready', () {
      expect(AspectExtractor.label('ux'), 'UX');
      expect(AspectExtractor.label('performance'), 'Performance');
    });
  });
}
