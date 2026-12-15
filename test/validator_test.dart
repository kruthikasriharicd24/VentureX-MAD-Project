import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/core/validator.dart';

void main() {
  group('Validator', () {
    test('accepts valid email', () {
      expect(Validator.email('founder@example.com'), isNull);
    });

    test('rejects malformed emails', () {
      for (final value in ['', 'abc', 'a@b', 'a@@b.com', 'a b@example.com']) {
        expect(Validator.email(value), isNotNull, reason: value);
      }
    });

    test('password requires eight chars, letter and digit', () {
      expect(Validator.password('Founder123'), isNull);
      for (final value in ['short1', 'lettersonly', '12345678']) {
        expect(Validator.password(value), isNotNull, reason: value);
      }
    });

    test('display name allows letters, spaces and dots', () {
      expect(Validator.displayName('Ava Sharma'), isNull);
      expect(Validator.displayName('R. Kumar'), isNull);
      expect(Validator.displayName('A'), isNotNull);
      expect(Validator.displayName('John3'), isNotNull);
    });

    test('confirmation must match the password exactly', () {
      expect(Validator.confirmPassword('Founder123', 'Founder123'), isNull);
      expect(Validator.confirmPassword('Founder123', ''), isNotNull);
      expect(Validator.confirmPassword('Founder123', 'founder123'), isNotNull);
      expect(Validator.confirmPassword('Founder123', 'Founder123 '), isNotNull);
    });

    test('rating must be one to five', () {
      for (var i = 1; i <= 5; i++) {
        expect(Validator.rating(i), isNull);
      }
      expect(Validator.rating(0), isNotNull);
      expect(Validator.rating(6), isNotNull);
    });

    test('review text has minimum length', () {
      expect(Validator.reviewText('Too short'), isNotNull);
      expect(
          Validator.reviewText('This service was reliable and the support team answered quickly.'),
          isNull);
    });

    test('review text has maximum length', () {
      expect(Validator.reviewText('a' * 501), isNotNull);
    });

    test('detects profanity-only review', () {
      expect(Validator.reviewText('damn shit crap bullshit'), isNotNull);
    });

    test('detects spam repetition', () {
      expect(Validator.reviewText(List.filled(9, 'great').join(' ')), isNotNull);
    });

    test('company name rules', () {
      expect(Validator.companyName('StudyLoop'), isNull);
      expect(Validator.companyName('PayPal India'), isNull);
      expect(Validator.companyName('A'), isNotNull);
      expect(Validator.companyName('###'), isNotNull);
      expect(Validator.companyName('a' * 61), isNotNull);
    });

    test('website is optional but validated when present', () {
      expect(Validator.website(''), isNull);
      expect(Validator.website('example.com'), isNull);
      expect(Validator.website('https://www.example.com/path?q=1'), isNull);
      expect(Validator.website('not a url'), isNotNull);
    });

    test('budget must be positive and sane', () {
      expect(Validator.budget('85000'), isNull);
      for (final value in ['0', '-5', 'abc', '999999999999']) {
        expect(Validator.budget(value), isNotNull, reason: value);
      }
    });

    test('team size must be integer one to five hundred', () {
      expect(Validator.teamSize('3'), isNull);
      for (final value in ['0', '501', '2.5']) {
        expect(Validator.teamSize(value), isNotNull, reason: value);
      }
    });

    test('problem statement length rules', () {
      expect(Validator.problemStatement('Too short problem'), isNotNull);
      expect(
          Validator.problemStatement(
              'Students struggle with expensive courses and confusing interfaces every single semester.'),
          isNull);
      expect(Validator.problemStatement('x' * 601), isNotNull);
    });

    test('sanitize trims and collapses whitespace', () {
      expect(Validator.sanitize('  Ava   Sharma \n'), 'Ava Sharma');
    });

    test('short field validates length', () {
      expect(Validator.shortField('Students', 'Target audience'), isNull);
      expect(Validator.shortField('S', 'Target audience'), isNotNull);
    });
  });
}
