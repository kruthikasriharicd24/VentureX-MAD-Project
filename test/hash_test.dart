import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/core/hash.dart';

void main() {
  group('PBKDF2 credential hashing', () {
    test('produces a versioned, salted hash', () {
      final hash = Hash.hashPassword('Demo1234', 'salt');
      expect(hash.startsWith('pbkdf2-sha256\$60000\$'), isTrue);
      expect(hash, isNot(contains('Demo1234')));
    });

    test('verifies the correct password and rejects the wrong one', () {
      final hash = Hash.hashPassword('Founder123', 'a-salt');
      expect(Hash.verify('Founder123', 'a-salt', hash), isTrue);
      expect(Hash.verify('wrong', 'a-salt', hash), isFalse);
    });

    test('changing the salt changes the derived key', () {
      expect(
        Hash.pbkdf2('pw', 'salt-a', iterations: 50),
        isNot(Hash.pbkdf2('pw', 'salt-b', iterations: 50)),
      );
    });

    test('legacy SHA-256 rows remain verifiable', () {
      final legacy = Hash.sha256('legacy-saltLegacy123');
      expect(Hash.isLegacy(legacy), isTrue);
      expect(Hash.verify('Legacy123', 'legacy-salt', legacy), isTrue);
    });
  });
}
