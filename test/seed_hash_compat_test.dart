import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/core/hash.dart';

void main() {
  const cases = <(String email, String password, String hash)>[
    (
      'demo@venturex.app',
      'Demo1234',
      'pbkdf2-sha256\$60000\$esTSGsdrVi52IHCulm5BaE3+wWff/tNaHAMzPXoKROY=',
    ),
    (
      'ava@venturex.app',
      'Review1234',
      'pbkdf2-sha256\$60000\$ciPUBkgnfmQT0l3SrrVJsv717W3M68I8K7PYmcgj/z4=',
    ),
    (
      'noah@venturex.app',
      'Review1234',
      'pbkdf2-sha256\$60000\$o18kKIwLJs21C5ThO+Qj6bAAUC7jbd4lM65Re4Kfulo=',
    ),
    (
      'mia@venturex.app',
      'Review1234',
      'pbkdf2-sha256\$60000\$6DeHAWNiys+/+aTDyOQjr3enzI/XZ0Or57836pCtenA=',
    ),
    (
      'leo@venturex.app',
      'Review1234',
      'pbkdf2-sha256\$60000\$rVsaP+eBIbzSqzRPyOE858kYfAbOS/5DFDWcKdIp//U=',
    ),
    (
      'zoe@venturex.app',
      'Review1234',
      'pbkdf2-sha256\$60000\$uKNkDzYjvhqvkU3gRpZ8dga5o/wDu8jdXJgxABysWBc=',
    ),
  ];

  test('pre-computed seed hashes verify with the on-device PBKDF2 implementation',
      () {
    for (var i = 0; i < cases.length; i++) {
      final item = cases[i];
      final salt = 'venturex-demo-salt-$i';
      expect(Hash.isLegacy(item.$3), isFalse, reason: item.$1);
      expect(Hash.verify(item.$2, salt, item.$3), isTrue, reason: item.$1);
      expect(Hash.verify('wrong-password', salt, item.$3), isFalse,
          reason: item.$1);
    }
  });

  test('seed hashes still match when generated at runtime', () {
    for (var i = 0; i < cases.length; i++) {
      final item = cases[i];
      final salt = 'venturex-demo-salt-$i';
      expect(Hash.hashPassword(item.$2, salt), item.$3, reason: item.$1);
    }
  });
}
