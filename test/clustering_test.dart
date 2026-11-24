import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/clustering.dart';

void main() {
  group('Deterministic negative-review clustering', () {
    final sentences = [
      'The pricing is expensive and the subscription fee is too high.',
      'The pricing is expensive and the subscription fee is too high.',
      'The pricing is expensive and the subscription fee is too high.',
      'The app crashes constantly and the interface is slow.',
      'The app crashes constantly and the interface is slow.',
    ];

    test('groups complaints into distinct themes', () {
      final themes = NegativeClusterer.cluster(sentences, k: 2);
      expect(themes.length, 2);
      expect(themes.map((theme) => theme.label).toSet().length, 2);
    });

    test('shares add up to all negative clauses', () {
      final themes = NegativeClusterer.cluster(sentences, k: 2);
      expect(themes.fold<double>(0, (sum, theme) => sum + theme.share), closeTo(1.0, 0.001));
      expect(themes.fold<int>(0, (sum, theme) => sum + theme.mentions), sentences.length);
    });

    test('representative sentence comes from the source data', () {
      final themes = NegativeClusterer.cluster(sentences, k: 2);
      for (final theme in themes) {
        expect(sentences, contains(theme.representative));
      }
    });

    test('empty input has no themes', () {
      expect(NegativeClusterer.cluster(const []), isEmpty);
    });

    test('deterministic across repeated runs', () {
      final first = NegativeClusterer.cluster(sentences, k: 2);
      final second = NegativeClusterer.cluster(sentences, k: 2);
      expect(first.map((theme) => theme.label), second.map((theme) => theme.label));
    });
  });
}
