import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/core/config.dart';

String _jwt(Map<String, dynamic> payload) {
  String segment(Map<String, dynamic> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${segment({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${segment(payload)}.c2lnbmF0dXJl';
}

void main() {
  const url = 'https://jhrnlwxkpgbclnnwdobx.supabase.co';
  const publishableKey = 'sb_publishable_abcdefghijklmnopqrstuvwxyz012345';

  group('VxConfig validation', () {
    test('accepts a project URL and publishable key', () {
      expect(VxConfig.issues(url: url, key: publishableKey), isEmpty);
    });

    test('accepts a legacy anon JWT but rejects a service_role JWT', () {
      final anon = _jwt({'role': 'anon', 'iss': 'supabase'});
      final secret = _jwt({'role': 'service_role', 'iss': 'supabase'});

      expect(VxConfig.issues(url: url, key: anon), isEmpty);
      expect(VxConfig.isSecretKey(secret), isTrue);
      expect(
        VxConfig.issues(url: url, key: secret).join(' '),
        contains('secret/service_role'),
      );
    });

    test('rejects sb_secret_ keys outright', () {
      expect(
        VxConfig.isSecretKey('sb_secret_abcdefghijklmnopqrstuvwxyz'),
        isTrue,
      );
      expect(
        VxConfig.issues(url: url, key: 'sb_secret_abcdefghijklmnopqrstuvwxyz')
            .join(' '),
        contains('secret/service_role'),
      );
    });

    test('reports missing values separately', () {
      final issues = VxConfig.issues(url: '', key: '');
      expect(issues, hasLength(2));
      expect(issues.join(' '), contains('SUPABASE_URL is missing'));
      expect(issues.join(' '), contains('SUPABASE_ANON_KEY is missing'));
    });

    test('rejects a non-project URL', () {
      expect(
        VxConfig.issues(url: 'http://example.com', key: publishableKey).join(),
        contains('project URL'),
      );
      expect(
        VxConfig.issues(url: 'https://example.com', key: publishableKey).join(),
        contains('project URL'),
      );
      expect(
        VxConfig.issues(
          url: 'https://jhrnlwxkpgbclnnwdobx.supabase.co/rest/v1',
          key: publishableKey,
        ).join(),
        contains('project URL'),
      );
    });

    test('allows localhost Supabase development over http', () {
      expect(
        VxConfig.issues(
          url: 'http://localhost:54321',
          key: _jwt({'role': 'anon'}),
        ),
        isEmpty,
      );
    });

    test('rejects a random string that is not a publishable/anon key', () {
      expect(
        VxConfig.issues(url: url, key: 'not-a-key').join(),
        contains('not a publishable'),
      );
      expect(
        VxConfig.issues(url: url, key: 'eyJhbGciOiJIUzI1NiJ9').join(),
        contains('not a publishable'),
      );
    });

    test('configuration error message names the setup and the local file', () {
      final message = VxConfig.configErrorMessage;
      expect(message, startsWith('Supabase is not configured.'));
      expect(message, contains(VxConfig.localDefinesFile));
    });
  });
}
