/// Centralised validation for every VentureX form and repository write.
/// Returns null when valid, otherwise the exact inline error message.
class Validator {
  Validator._();

  static final RegExp emailRegex =
      RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
  static final RegExp nameRegex = RegExp(r"^[A-Za-z][A-Za-z .'-]{1,49}$");
  static final RegExp companyNameRegex =
      RegExp(r"^[A-Za-z0-9][A-Za-z0-9 .&'()-]{1,58}$");
  static final RegExp websiteRegex = RegExp(
      r'^(https?://)?(www\.)?[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+(:[0-9]{2,5})?(/[A-Za-z0-9._~/?#&=%+-]*)?$');
  static final RegExp wordsRegex = RegExp(r'[a-z]+');

  static const Set<String> _profanity = {
    'shit',
    'fuck',
    'bullshit',
    'idiot',
    'stupid',
    'damn',
    'crap'
  };
  static const Set<String> _spamStopWords = {
    'the',
    'and',
    'is',
    'are',
    'this',
    'that',
    'with',
    'for',
    'very',
    'really',
    'just'
  };

  /// Removes control characters, collapses repeated spaces/tabs and trims.
  static String sanitize(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(rune < 32 && char != '\n' && char != '\t' ? ' ' : char);
    }
    return buffer.toString().replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }

  static String? email(String value) {
    final clean = sanitize(value);
    if (clean.isEmpty) return 'Email is required';
    if (!emailRegex.hasMatch(clean)) return 'Enter a valid email address';
    if (clean.length > 120) return 'Email is too long';
    return null;
  }

  static String? password(String value) {
    if (value.length < 8) {
      return 'Use at least 8 characters';
    }
    if (!value.contains(RegExp(r'[A-Za-z]'))) {
      return 'Include at least one letter';
    }
    if (!value.contains(RegExp(r'[0-9]'))) return 'Include at least one digit';
    if (value.length > 64) {
      return 'Password is too long';
    }
    return null;
  }

  /// Confirmation must match exactly. The comparison is case- and
  /// whitespace-sensitive on purpose: a password is not a display name.
  static String? confirmPassword(String password, String confirmation) {
    if (confirmation.isEmpty) return 'Confirm your password';
    if (confirmation != password) return 'Passwords do not match';
    return null;
  }

  static String? displayName(String value) {
    final clean = sanitize(value);
    if (clean.length < 2 || clean.length > 50) {
      return 'Name must be 2-50 characters';
    }
    if (!nameRegex.hasMatch(clean)) return 'Use letters only';
    return null;
  }

  static String? role(String value) {
    final v = value.trim().toLowerCase();
    if (v.isEmpty) {
      return 'Select a role';
    }
    if (v != 'entrepreneur' && v != 'reviewer') {
      return 'Select a valid role';
    }
    return null;
  }

  static String? locationField(String value, String label) {
    final clean = sanitize(value);
    if (clean.isEmpty) return '$label is required';
    if (clean.length < 2) {
      return '$label is too short';
    }
    if (clean.length > 60) {
      return '$label is too long';
    }
    return null;
  }

  static String? phone(String value) {
    final clean = sanitize(value);
    if (clean.isEmpty) return 'Phone number is required';
    final digits = clean.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8 || digits.length > 15) {
      return 'Enter a valid phone number';
    }
    if (!RegExp(r'^[0-9+()\- ]+$').hasMatch(clean)) {
      return 'Phone number contains invalid characters';
    }
    return null;
  }

  static String? rating(int value) =>
      value >= 1 && value <= 5 ? null : 'Rating must be between 1 and 5';

  static String? reviewText(String value) {
    final clean = sanitize(value);
    if (clean.length < 20) {
      return 'Write at least 20 characters (${clean.length}/20)';
    }
    if (clean.length > 500) {
      return 'Keep it under 500 characters (${clean.length}/500)';
    }
    if (isProfanityOnly(clean)) return 'Please write constructive feedback';
    if (isSpam(clean)) return 'Repetitive text looks like spam';
    return null;
  }

  static String? reviewTitle(String value) {
    final clean = sanitize(value);
    if (clean.length < 3) return 'Title must be at least 3 characters';
    if (clean.length > 80) return 'Title must be at most 80 characters';
    return null;
  }

  static String? companyName(String value) {
    final clean = sanitize(value);
    if (clean.length < 2 || clean.length > 60) {
      return 'Company name must be 2-60 characters';
    }
    if (!companyNameRegex.hasMatch(clean)) {
      return 'Use letters, numbers and basic punctuation';
    }
    return null;
  }

  static String? website(String value) {
    final clean = sanitize(value);
    if (clean.isEmpty) return null;
    if (clean.length > 200) return 'Website URL is too long';
    if (!websiteRegex.hasMatch(clean)) return 'Enter a valid URL (example.com)';
    return null;
  }

  static String? description(String value) {
    final clean = sanitize(value);
    if (clean.length < 20) {
      return 'Describe the company in at least 20 characters';
    }
    if (clean.length > 600) return 'Keep the description under 600 characters';
    return null;
  }

  static String? budget(String value) {
    final clean = sanitize(value);
    if (clean.isEmpty) return 'Budget is required';
    final parsed = double.tryParse(clean);
    if (parsed == null || parsed.isNaN) return 'Enter a number';
    if (parsed <= 0) return 'Budget must be greater than zero';
    if (parsed > 100000000) return 'Budget is unrealistically high';
    return null;
  }

  static String? teamSize(String value) {
    final clean = sanitize(value);
    if (clean.isEmpty) return 'Team size is required';
    final parsed = int.tryParse(clean);
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 1 || parsed > 500) return 'Team size must be 1-500';
    return null;
  }

  static String? problemStatement(String value) {
    final clean = sanitize(value);
    if (clean.length < 30) {
      return 'Describe the problem in at least 30 characters (${clean.length}/30)';
    }
    if (clean.length > 600) {
      return 'Keep the problem statement under 600 characters (${clean.length}/600)';
    }
    return null;
  }

  static String? shortField(String value, String label,
      {int min = 2, int max = 120}) {
    final clean = sanitize(value);
    if (clean.length < min) return '$label must be at least $min characters';
    if (clean.length > max) return '$label must be at most $max characters';
    return null;
  }

  static bool isProfanityOnly(String text) {
    final words = wordsRegex
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();
    if (words.isEmpty) return true;
    return words.every(_profanity.contains);
  }

  static bool isSpam(String text) {
    final words = wordsRegex
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();
    if (words.length < 8) return false;
    final meaningful = words.where((w) => !_spamStopWords.contains(w)).toList();
    if (meaningful.isEmpty) return false;
    final counts = <String, int>{};
    for (final word in meaningful) {
      counts[word] = (counts[word] ?? 0) + 1;
    }
    final maxWordCount = counts.values.reduce((a, b) => a > b ? a : b);
    if (maxWordCount / meaningful.length > 0.45) return true;
    if (words.length >= 9) {
      final grams = <String, int>{};
      for (var i = 0; i + 2 < words.length; i++) {
        final gram = '${words[i]} ${words[i + 1]} ${words[i + 2]}';
        grams[gram] = (grams[gram] ?? 0) + 1;
      }
      if (grams.values.any((count) => count >= 3)) return true;
    }
    return false;
  }
}
