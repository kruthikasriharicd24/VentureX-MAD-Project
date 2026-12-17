import 'dart:math' show min;

import 'package:sqflite/sqflite.dart' show DatabaseExecutor;

import 'package:venturex/data/database.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/sentiment.dart';

/// Deterministic synthetic benchmark dataset.
///
/// The local SQLite file is no longer an auth or data backend; it is a cache
/// used by the on-device evaluator. The seeded catalogue is therefore clearly
/// synthetic: every company receives between [minReviewsPerCompany] and
/// [maxReviewsPerCompany] reviews, written by dedicated synthetic reviewer
/// accounts that cannot sign in.
class SeedData {
  SeedData._();

  static const List<String> categories = [
    'EdTech',
    'FinTech',
    'Food Delivery',
    'HealthTech',
    'E-commerce',
    'Mobility',
    'SaaS',
  ];

  /// Review volume contract for every seeded company.
  static const int minReviewsPerCompany = 100;
  static const int maxReviewsPerCompany = 150;

  /// Number of synthetic reviewer accounts shared across companies.
  static const int syntheticReviewerCount = 150;

  /// Pre-computed PBKDF2-HMAC-SHA256 hashes (60 000 iterations, 32-byte key).
  /// They are generated once at build time so first launch inserts the legacy
  /// showcase users without running six pure-Dart KDFs on the UI isolate — that
  /// alone shaved ~25 seconds off cold start on a mid-range emulator. These
  /// identities are local-only fixtures: sign-in is handled exclusively by
  /// Supabase and their seeded reviews are removed during the synthetic seed.
  static const List<_SeedUser> _users = [
    _SeedUser(
      'demo@venturex.app',
      'Demo Founder',
      'pbkdf2-sha256\$60000\$esTSGsdrVi52IHCulm5BaE3+wWff/tNaHAMzPXoKROY=',
    ),
    _SeedUser(
      'ava@venturex.app',
      'Ava Sharma',
      'pbkdf2-sha256\$60000\$ciPUBkgnfmQT0l3SrrVJsv717W3M68I8K7PYmcgj/z4=',
    ),
    _SeedUser(
      'noah@venturex.app',
      'Noah Miller',
      'pbkdf2-sha256\$60000\$o18kKIwLJs21C5ThO+Qj6bAAUC7jbd4lM65Re4Kfulo=',
    ),
    _SeedUser(
      'mia@venturex.app',
      'Mia Chen',
      'pbkdf2-sha256\$60000\$6DeHAWNiys+/+aTDyOQjr3enzI/XZ0Or57836pCtenA=',
    ),
    _SeedUser(
      'leo@venturex.app',
      'Leo Martin',
      'pbkdf2-sha256\$60000\$rVsaP+eBIbzSqzRPyOE858kYfAbOS/5DFDWcKdIp//U=',
    ),
    _SeedUser(
      'zoe@venturex.app',
      'Zoe Patel',
      'pbkdf2-sha256\$60000\$uKNkDzYjvhqvkU3gRpZ8dga5o/wDu8jdXJgxABysWBc=',
    ),
  ];

  static const List<_SeedCompany> _companies = [
    _SeedCompany('Coursera', 'EdTech', 'coursera.org',
        'Online learning platform partnering with universities for courses and professional certificates.'),
    _SeedCompany('Udemy', 'EdTech', 'udemy.com',
        'Marketplace of instructor-led video courses covering technical and creative skills with lifetime access.'),
    _SeedCompany('Duolingo', 'EdTech', 'duolingo.com',
        'Gamified language-learning app with short daily lessons and streak-based motivation.'),
    _SeedCompany('Khan Academy', 'EdTech', 'khanacademy.org',
        'Non-profit providing free video lessons and practice exercises for school subjects.'),
    _SeedCompany('PayPal', 'FinTech', 'paypal.com',
        'Global digital wallet and online payment processor for consumers and merchants.'),
    _SeedCompany('Stripe', 'FinTech', 'stripe.com',
        'Developer-first payments infrastructure for internet businesses with extensive APIs.'),
    _SeedCompany('Mint', 'FinTech', 'mint.intuit.com',
        'Personal finance app that aggregates accounts, tracks spending and builds budgets.'),
    _SeedCompany('Chime', 'FinTech', 'chime.com',
        'Neobank offering fee-free checking, automatic savings and early paycheck access.'),
    _SeedCompany('Uber Eats', 'Food Delivery', 'ubereats.com',
        'On-demand food delivery marketplace connecting restaurants, couriers and customers.'),
    _SeedCompany('DoorDash', 'Food Delivery', 'doordash.com',
        'Local delivery platform for restaurant meals, groceries and convenience items.'),
    _SeedCompany('Zomato', 'Food Delivery', 'zomato.com',
        'Restaurant discovery and food delivery service with ratings and dining offers.'),
    _SeedCompany('Deliveroo', 'Food Delivery', 'deliveroo.co.uk',
        'Premium restaurant delivery service operating in dense urban areas.'),
    _SeedCompany('Teladoc', 'HealthTech', 'teladochealth.com',
        'Telehealth provider offering virtual doctor visits and chronic condition management.'),
    _SeedCompany('MyFitnessPal', 'HealthTech', 'myfitnesspal.com',
        'Calorie counting and nutrition tracking app with a large food database.'),
    _SeedCompany('Practo', 'HealthTech', 'practo.com',
        'Doctor discovery, appointment booking and teleconsultation platform for patients.'),
    _SeedCompany('Amazon', 'E-commerce', 'amazon.com',
        'Large online marketplace with fast shipping, subscription benefits and vast product choice.'),
    _SeedCompany('eBay', 'E-commerce', 'ebay.com',
        'Auction and fixed-price marketplace for new, refurbished and second-hand goods.'),
    _SeedCompany('Etsy', 'E-commerce', 'etsy.com',
        'Marketplace focused on handmade, vintage and creative goods from independent sellers.'),
    _SeedCompany('Shopify', 'E-commerce', 'shopify.com',
        'Hosted storefront and commerce platform that lets merchants sell online and in person.'),
    _SeedCompany('Uber', 'Mobility', 'uber.com',
        'Ride-hailing marketplace matching drivers and riders with real-time pricing.'),
    _SeedCompany('Lyft', 'Mobility', 'lyft.com',
        'Ride-sharing service focused on friendly drivers and regional coverage.'),
    _SeedCompany('Bolt', 'Mobility', 'bolt.eu',
        'European mobility platform offering rides, scooters and car sharing.'),
    _SeedCompany('Slack', 'SaaS', 'slack.com',
        'Team messaging workspace with channels, search and hundreds of integrations.'),
    _SeedCompany('Notion', 'SaaS', 'notion.so',
        'Connected workspace combining docs, wikis, databases and project tracking.'),
    _SeedCompany('Zoom', 'SaaS', 'zoom.us',
        'Video conferencing platform with meetings, webinars and cloud recording.'),
  ];

  static const List<_SeedReview> _templates = [
    _SeedReview(
        'Excellent value for the price',
        'The pricing is fair and the app is easy to use. I recommend it to students starting out.',
        5,
        'price,ux',
        0.6351489523872873),
    _SeedReview(
        'Too expensive for students',
        'The pricing is expensive and the subscription fee is hard to justify. Cheaper alternatives exist.',
        2,
        'price',
        -0.3941185679308146),
    _SeedReview(
        'Smooth and reliable experience',
        'Works reliably every day and the interface is intuitive. Support answered my question quickly.',
        5,
        'ux,reliability,support',
        0.5827829453479101),
    _SeedReview(
        'Support never replied',
        'Support was unhelpful and ignored my ticket for days. Very frustrating experience.',
        1,
        'support',
        -0.8798266996519848),
    _SeedReview(
        'Great support team',
        'The support team was friendly and responsive. They fixed my issue in one chat session.',
        5,
        'support,ux',
        0.39411856793081457),
    _SeedReview(
        'App crashes constantly',
        'The app crashes on launch and the bugs make it unusable. Very disappointing and unreliable.',
        1,
        'ux,reliability',
        -0.945936183533936),
    _SeedReview(
        'Fast delivery and clear tracking',
        'Delivery arrived early and tracking was accurate. Packaging was clean and the order was correct.',
        5,
        'delivery,trust',
        0.525083943312195),
    _SeedReview(
        'Delivery always late',
        'Delivery was late twice and the courier never arrived on time. Tracking was missing for hours.',
        2,
        'delivery',
        0.0),
    _SeedReview(
        'Trustworthy and transparent',
        'I trust this service. Payments are secure, refunds are transparent and there are no hidden charges.',
        5,
        'trust,price',
        0.8700616617426719),
    _SeedReview(
        'Data privacy concerns',
        'Privacy settings are unclear and my data felt exposed. I am concerned about security and hidden charges.',
        2,
        'trust,price',
        -0.525083943312195),
    _SeedReview(
        'Intuitive design saves time',
        'The clean design and intuitive navigation make everyday tasks quick and pleasant.',
        5,
        'ux',
        0.8482836399575129),
    _SeedReview(
        'Confusing interface',
        'The interface is confusing and clunky. Search is slow and I could not find basic settings.',
        2,
        'ux,reliability',
        -0.7615941559557649),
    _SeedReview(
        'Dependable during peak hours',
        'The service stayed stable during peak hours. No downtime and the experience was smooth.',
        5,
        'reliability,ux',
        0.0),
    _SeedReview(
        'Unreliable service',
        'Frequent downtime and outages make this unreliable. It failed during an important deadline.',
        1,
        'reliability',
        -0.8232006455858832),
    _SeedReview(
        'Helpful onboarding',
        'Helpful instructions and a friendly team made onboarding easy. I would recommend it to beginners.',
        5,
        'support,ux',
        0.8889014796847765),
    _SeedReview(
        'Rude staff and slow response',
        'Staff were rude and response times were terrible. My complaint was ignored for a week.',
        1,
        'support,trust',
        -0.9051482536448665),
    _SeedReview(
        'Affordable and worth it',
        'Affordable plans with generous free tier. The value for money is excellent for small teams.',
        5,
        'price',
        0.8889014796847765),
    _SeedReview(
        'Overpriced premium plan',
        'The premium plan is overpriced and the fee increases every year without clear value.',
        2,
        'price,trust',
        -0.7615941559557649),
    _SeedReview(
        'Secure and reliable payments',
        'Payments are fast, secure and reliable. The refund process was transparent and quick.',
        5,
        'trust,reliability',
        0.8889014796847765),
    _SeedReview(
        'Hidden charges at checkout',
        'Hidden charges appeared at checkout and billing was unclear. I regret using this service.',
        1,
        'price,trust',
        -0.7615941559557649),
    _SeedReview(
        'Great user experience overall',
        'Clean screens, useful search and a smooth experience. It works well on mobile and desktop.',
        5,
        'ux',
        0.8232006455858832),
    _SeedReview(
        'Slow and buggy',
        'The app is slow and buggy with constant errors. Every update seems to break something else.',
        2,
        'ux,reliability',
        -0.6351489523872873),
    _SeedReview(
        'Consistent quality',
        'Consistent quality, reliable service and fair pricing. It has become part of my daily routine.',
        5,
        'reliability,price',
        0.6351489523872873),
    _SeedReview(
        'Delivery tracking missing',
        'My order was delayed and there was no delivery tracking. Support could not explain where it was.',
        2,
        'delivery,support',
        -0.32151273753163434),
  ];

  /// Neutral closing sentences used to vary otherwise identical templates.
  /// Sentiment is always recomputed from the combined text, so a suffix can
  /// never leave a stored score out of sync with the on-device lexicon.
  static const List<String> _reviewSuffixes = [
    '',
    ' Same experience after a second week of use.',
    ' I tested it on both mobile and desktop.',
    ' Shared this feedback after a month of steady use.',
  ];

  static final List<_PlannedReview> _plan = _buildPlan();
  static final Map<int, String> _textCache = {};
  static final Map<int, double> _sentimentCache = {};

  static List<_PlannedReview> _buildPlan() {
    final plan = <_PlannedReview>[];
    var rank = 0;
    for (var companyIndex = 0;
        companyIndex < _companies.length;
        companyIndex++) {
      final count = reviewsForCompany(companyIndex);
      for (var slot = 0; slot < count; slot++) {
        plan.add(
          _PlannedReview(
            companyIndex: companyIndex,
            reviewerSlot:
                (companyIndex * 37 + slot * 53) % syntheticReviewerCount,
            templateIndex: (companyIndex * 11 + slot * 7) % _templates.length,
            suffixIndex: (companyIndex + slot * 5) % _reviewSuffixes.length,
            rank: rank++,
          ),
        );
      }
    }
    return List.unmodifiable(plan);
  }

  /// Deterministic 100-150 review volume for a company. The formula depends
  /// only on the company index, so previews, tests and the SQLite seed always
  /// agree without storing a hardcoded count per company.
  static int reviewsForCompany(int companyIndex) {
    var state = (0x9E3779B9 ^ ((companyIndex + 1) * 0x85EBCA6B)) & 0xFFFFFFFF;
    state = (state * 1664525 + 1013904223) & 0xFFFFFFFF;
    state ^= state >> 13;
    const span = maxReviewsPerCompany - minReviewsPerCompany + 1;
    return minReviewsPerCompany + (state % span);
  }

  static String _textFor(_PlannedReview review) {
    final key = review.templateIndex * 16 + review.suffixIndex;
    return _textCache.putIfAbsent(
      key,
      () => '${_templates[review.templateIndex].text}'
          '${_reviewSuffixes[review.suffixIndex]}',
    );
  }

  static double _sentimentFor(_PlannedReview review) {
    final key = review.templateIndex * 16 + review.suffixIndex;
    return _sentimentCache.putIfAbsent(
      key,
      () => SentimentScorer.score(_textFor(review)),
    );
  }

  /// Idempotent seed + repair.
  ///
  /// Companies are inserted once. Synthetic reviewers and their feedback are
  /// ensured on every open, which also upgrades a database created by an older
  /// build that only had six reviews per company. Legacy bundled reviews are
  /// removed first; user-authored rows are never touched.
  static Future<void> seed(AppDatabase db) async {
    final existingSynthetic = await _countSyntheticReviews(db.db);
    if (existingSynthetic == _plan.length) return;

    final now = DateTime.now().millisecondsSinceEpoch;

    String q(String value) => "'${value.replaceAll("'", "''")}'";
    Future<int> maxId(DatabaseExecutor executor, String table) async {
      final rows = await executor.rawQuery(
        'SELECT COALESCE(MAX(id), 0) AS max_id FROM $table',
      );
      return (rows.first['max_id'] as num?)?.toInt() ?? 0;
    }

    await db.transaction((tx) async {
      // Every read must go through `tx`; using the outer connection here makes
      // sqflite report "database has been locked for 10 seconds".
      final userBase = await maxId(tx, 'users');
      final companyBase = await maxId(tx, 'companies');

      final userRows = <String>[
        for (var i = 0; i < _users.length; i++)
          '(${userBase + i + 1}, ${q(_users[i].email)}, '
              '${q(_users[i].passwordHash)}, ${q('venturex-demo-salt-$i')}, '
              '${q(_users[i].displayName)}, $now, 0)',
      ];
      await tx.rawInsert(
        'INSERT OR IGNORE INTO users '
        '(id, email, password_hash, salt, display_name, created_at, '
        'is_synthetic) VALUES ${userRows.join(', ')}',
      );

      final reviewerRows = <String>[
        for (var slot = 0; slot < syntheticReviewerCount; slot++)
          '(NULL, ${q(_reviewerEmail(slot))}, ${q('')}, ${q('')}, '
              '${q(_reviewerName(slot))}, $now, 1)',
      ];
      await tx.rawInsert(
        'INSERT OR IGNORE INTO users '
        '(id, email, password_hash, salt, display_name, created_at, '
        'is_synthetic) VALUES ${reviewerRows.join(', ')}',
      );

      final companyRows = <String>[
        for (var i = 0; i < _companies.length; i++)
          '(${companyBase + i + 1}, ${q(_companies[i].name)}, '
              '${q(_companies[i].name.toLowerCase())}, '
              '${q(_companies[i].category)}, '
              '${q(_companies[i].description)}, '
              '${q('https://${_companies[i].domain}')}, '
              '${userBase + 1}, ${now - i * 86400000})',
      ];
      await tx.rawInsert(
        'INSERT OR IGNORE INTO companies '
        '(id, name, normalized_name, category, description, website, '
        'created_by, created_at) VALUES ${companyRows.join(', ')}',
      );

      // Remove the bundled six-reviews-per-company demo rows from older
      // installs. They belong to the seeded showcase accounts, never to a real
      // signed-in user.
      final legacyEmails = _users.map((user) => q(user.email)).join(', ');
      await tx.rawDelete(
        'DELETE FROM reviews WHERE user_id IN '
        '(SELECT id FROM users WHERE email IN ($legacyEmails))',
      );

      final companyIds = <int>[
        for (final row
            in await tx.query('companies', columns: ['id'], orderBy: 'id ASC'))
          (row['id'] as num).toInt(),
      ];
      if (companyIds.length < _companies.length) {
        throw StateError('Synthetic seed expected ${_companies.length} '
            'companies but found ${companyIds.length}.');
      }

      final reviewerIds = <int, int>{};
      final reviewerRecords = await tx.query(
        'users',
        columns: ['id', 'email'],
        where: 'is_synthetic = 1',
      );
      for (final row in reviewerRecords) {
        final slot = _reviewerSlot(row['email'] as String? ?? '');
        if (slot != null) reviewerIds[slot] = (row['id'] as num).toInt();
      }
      if (reviewerIds.length != syntheticReviewerCount) {
        throw StateError('Synthetic seed expected $syntheticReviewerCount '
            'reviewer accounts but found ${reviewerIds.length}.');
      }

      final reviewRows = <String>[];
      for (final review in _plan) {
        final companyId = companyIds[review.companyIndex];
        final reviewerId = reviewerIds[review.reviewerSlot];
        final template = _templates[review.templateIndex];
        final createdAt = now - review.rank * 4 * 3600000;
        reviewRows.add(
          '($companyId, $reviewerId, ${template.rating}, '
          '${q(template.title)}, ${q(_textFor(review))}, '
          '${q(template.aspects)}, ${_sentimentFor(review)}, '
          '$createdAt, $createdAt, 0, 1)',
        );
      }
      await _insertReviews(tx, reviewRows);
    });

    final report = await verify(db);
    if (!report.isValid) {
      throw StateError('Synthetic review verification failed: '
          '${report.summary}');
    }
  }

  static Future<int> _countSyntheticReviews(DatabaseExecutor executor) async {
    final rows = await executor.rawQuery(
      'SELECT COUNT(*) AS count FROM reviews WHERE is_synthetic = 1',
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  static Future<void> _insertReviews(
    DatabaseExecutor executor,
    List<String> rows,
  ) async {
    const chunkSize = 200;
    for (var start = 0; start < rows.length; start += chunkSize) {
      final end = min(start + chunkSize, rows.length);
      await executor.rawInsert(
        'INSERT OR IGNORE INTO reviews '
        '(company_id, user_id, rating, title, text, aspects, '
        'sentiment_score, created_at, updated_at, helpful_count, '
        'is_synthetic) VALUES ${rows.sublist(start, end).join(', ')}',
      );
    }
  }

  static String _reviewerEmail(int slot) =>
      'synthetic.reviewer.${(slot + 1).toString().padLeft(3, '0')}'
      '@venturex.invalid';

  static String _reviewerName(int slot) =>
      'Synthetic Reviewer ${(slot + 1).toString().padLeft(3, '0')}';

  static int? _reviewerSlot(String email) {
    const prefix = 'synthetic.reviewer.';
    const suffix = '@venturex.invalid';
    if (!email.startsWith(prefix) || !email.endsWith(suffix)) return null;
    final digits = email.substring(prefix.length, email.length - suffix.length);
    final number = int.tryParse(digits);
    return number == null ? null : number - 1;
  }

  /// Deterministic, database-free view of the seeded companies.
  ///
  /// Used by tests to exercise the exact first-launch demo evaluation without
  /// needing a platform SQLite implementation.
  static List<CompanyEntity> previewCompanies() => [
        for (var i = 0; i < _companies.length; i++)
          CompanyEntity(
            id: i + 1,
            name: _companies[i].name,
            normalizedName: _companies[i].name.toLowerCase(),
            category: _companies[i].category,
            description: _companies[i].description,
            website: 'https://${_companies[i].domain}',
            createdBy: 1,
            createdAt: i,
          ),
      ];

  /// Deterministic, database-free view of the synthetic review catalogue.
  static List<ReviewEntity> previewReviews() => [
        for (var i = 0; i < _plan.length; i++)
          ReviewEntity(
            id: i + 1,
            companyId: _plan[i].companyIndex + 1,
            userId: _plan[i].reviewerSlot + 1,
            rating: _templates[_plan[i].templateIndex].rating,
            title: _templates[_plan[i].templateIndex].title,
            text: _textFor(_plan[i]),
            aspects: _templates[_plan[i].templateIndex].aspects,
            sentimentScore: _sentimentFor(_plan[i]),
            createdAt: _plan[i].rank,
            updatedAt: _plan[i].rank,
            isSynthetic: true,
          ),
      ];

  /// Per-company verification of the in-memory catalogue. It checks the
  /// volume contract, reviewer uniqueness within each company and stored
  /// sentiment against the current lexicon.
  static SeedVerification verifyPreview() {
    final counts = <int, int>{};
    final reviewers = <int, Set<int>>{};
    var sentimentMismatches = 0;
    var syntheticLabelMismatches = 0;
    for (final template in _templates) {
      if ((template.sentiment - SentimentScorer.score(template.text)).abs() >
          0.000001) {
        sentimentMismatches++;
      }
    }
    for (final review in previewReviews()) {
      counts.update(review.companyId, (value) => value + 1, ifAbsent: () => 1);
      reviewers.putIfAbsent(review.companyId, () => <int>{}).add(review.userId);
      if ((review.sentimentScore - SentimentScorer.score(review.text)).abs() >
          0.000001) {
        sentimentMismatches++;
      }
      if (!review.isSynthetic) syntheticLabelMismatches++;
    }
    final invalidCompanies = <int>[];
    for (var company = 1; company <= _companies.length; company++) {
      final count = counts[company] ?? 0;
      final unique = reviewers[company]?.length ?? 0;
      if (count < minReviewsPerCompany ||
          count > maxReviewsPerCompany ||
          unique != count) {
        invalidCompanies.add(company);
      }
    }
    return SeedVerification(
      companyCount: _companies.length,
      reviewCount: _plan.length,
      minPerCompany: counts.values.isEmpty ? 0 : counts.values.reduce(min),
      maxPerCompany: counts.values.isEmpty
          ? 0
          : counts.values.reduce((a, b) => a > b ? a : b),
      companiesInRange: _companies.length - invalidCompanies.length,
      invalidCompanies: List.unmodifiable(invalidCompanies),
      sentimentMismatches: sentimentMismatches,
      labelMismatches: syntheticLabelMismatches,
    );
  }

  /// Per-company verification against the local SQLite cache.
  static Future<SeedVerification> verify(AppDatabase db) async {
    final rows = await db.db.rawQuery('''
      SELECT c.id AS company_id,
             COUNT(r.id) AS total,
             SUM(CASE WHEN r.is_synthetic = 1 THEN 1 ELSE 0 END) AS synthetic
      FROM companies c
      LEFT JOIN reviews r ON r.company_id = c.id
      GROUP BY c.id
      ORDER BY c.id ASC
    ''');
    var minCount = 0;
    var maxCount = 0;
    var inRange = 0;
    var total = 0;
    final invalid = <int>[];
    for (var i = 0; i < rows.length; i++) {
      final companyId = (rows[i]['company_id'] as num).toInt();
      final count = (rows[i]['synthetic'] as num?)?.toInt() ?? 0;
      total += count;
      if (i == 0) {
        minCount = count;
        maxCount = count;
      } else {
        if (count < minCount) minCount = count;
        if (count > maxCount) maxCount = count;
      }
      if (count < minReviewsPerCompany || count > maxReviewsPerCompany) {
        invalid.add(companyId);
      } else {
        inRange++;
      }
    }
    return SeedVerification(
      companyCount: rows.length,
      reviewCount: total,
      minPerCompany: minCount,
      maxPerCompany: maxCount,
      companiesInRange: inRange,
      invalidCompanies: List.unmodifiable(invalid),
      sentimentMismatches: 0,
      labelMismatches: 0,
    );
  }
}

/// Result of the per-company synthetic-review verification.
class SeedVerification {
  const SeedVerification({
    required this.companyCount,
    required this.reviewCount,
    required this.minPerCompany,
    required this.maxPerCompany,
    required this.companiesInRange,
    required this.invalidCompanies,
    required this.sentimentMismatches,
    required this.labelMismatches,
  });

  final int companyCount;
  final int reviewCount;
  final int minPerCompany;
  final int maxPerCompany;
  final int companiesInRange;
  final List<int> invalidCompanies;
  final int sentimentMismatches;
  final int labelMismatches;

  bool get isValid =>
      companyCount > 0 &&
      companiesInRange == companyCount &&
      invalidCompanies.isEmpty &&
      sentimentMismatches == 0 &&
      labelMismatches == 0;

  String get summary => '$companiesInRange/$companyCount companies within '
      '${SeedData.minReviewsPerCompany}-${SeedData.maxReviewsPerCompany} '
      'synthetic reviews (min $minPerCompany, max $maxPerCompany, '
      'total $reviewCount).';
}

class _PlannedReview {
  const _PlannedReview({
    required this.companyIndex,
    required this.reviewerSlot,
    required this.templateIndex,
    required this.suffixIndex,
    required this.rank,
  });

  final int companyIndex;
  final int reviewerSlot;
  final int templateIndex;
  final int suffixIndex;
  final int rank;
}

class _SeedUser {
  final String email;
  final String displayName;
  final String passwordHash;

  const _SeedUser(this.email, this.displayName, this.passwordHash);
}

class _SeedCompany {
  final String name;
  final String category;
  final String domain;
  final String description;

  const _SeedCompany(this.name, this.category, this.domain, this.description);
}

class _SeedReview {
  final String title;
  final String text;
  final int rating;
  final String aspects;
  final double sentiment;

  const _SeedReview(
    this.title,
    this.text,
    this.rating,
    this.aspects,
    this.sentiment,
  );
}
