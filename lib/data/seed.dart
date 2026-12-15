import 'package:sqflite/sqflite.dart' show DatabaseExecutor;

import 'package:venturex/data/database.dart';
import 'package:venturex/data/models.dart';

/// Deterministic first-launch seed: 6 users, 25 companies, 150 reviews.
class SeedData {
  SeedData._();

  static const List<String> categories = [
    'EdTech', 'FinTech', 'Food Delivery', 'HealthTech', 'E-commerce', 'Mobility', 'SaaS'
  ];

  /// True for the six bundled showcase accounts. Those accounts are demo-only,
  /// so their sign-in session is intentionally not restored on a cold start:
  /// the app should ask for real details rather than reopening as Demo Founder.
  static bool isSeedEmail(String email) =>
      _users.any((user) => user.email == email.trim().toLowerCase());

  /// Pre-computed PBKDF2-HMAC-SHA256 hashes (60 000 iterations, 32-byte key).
  /// They are generated once at build time so first launch inserts six users
  /// without running six pure-Dart KDFs on the UI isolate — that alone shaved
  /// ~25 seconds off cold start on a mid-range emulator.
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
    _SeedReview('Excellent value for the price',
        'The pricing is fair and the app is easy to use. I recommend it to students starting out.',
        5, 'price,ux', 0.6351489523872873),
    _SeedReview('Too expensive for students',
        'The pricing is expensive and the subscription fee is hard to justify. Cheaper alternatives exist.',
        2, 'price', -0.3941185679308146),
    _SeedReview('Smooth and reliable experience',
        'Works reliably every day and the interface is intuitive. Support answered my question quickly.',
        5, 'ux,reliability,support', 0.5827829453479101),
    _SeedReview('Support never replied',
        'Support was unhelpful and ignored my ticket for days. Very frustrating experience.',
        1, 'support', -0.8798266996519848),
    _SeedReview('Great support team',
        'The support team was friendly and responsive. They fixed my issue in one chat session.',
        5, 'support,ux', 0.39411856793081457),
    _SeedReview('App crashes constantly',
        'The app crashes on launch and the bugs make it unusable. Very disappointing and unreliable.',
        1, 'ux,reliability', -0.945936183533936),
    _SeedReview('Fast delivery and clear tracking',
        'Delivery arrived early and tracking was accurate. Packaging was clean and the order was correct.',
        5, 'delivery,trust', 0.525083943312195),
    _SeedReview('Delivery always late',
        'Delivery was late twice and the courier never arrived on time. Tracking was missing for hours.',
        2, 'delivery', 0.0),
    _SeedReview('Trustworthy and transparent',
        'I trust this service. Payments are secure, refunds are transparent and there are no hidden charges.',
        5, 'trust,price', 0.8700616617426719),
    _SeedReview('Data privacy concerns',
        'Privacy settings are unclear and my data felt exposed. I am concerned about security and hidden charges.',
        2, 'trust,price', -0.525083943312195),
    _SeedReview('Intuitive design saves time',
        'The clean design and intuitive navigation make everyday tasks quick and pleasant.',
        5, 'ux', 0.8482836399575129),
    _SeedReview('Confusing interface',
        'The interface is confusing and clunky. Search is slow and I could not find basic settings.',
        2, 'ux,reliability', -0.7615941559557649),
    _SeedReview('Dependable during peak hours',
        'The service stayed stable during peak hours. No downtime and the experience was smooth.',
        5, 'reliability,ux', 0.0),
    _SeedReview('Unreliable service',
        'Frequent downtime and outages make this unreliable. It failed during an important deadline.',
        1, 'reliability', -0.8232006455858832),
    _SeedReview('Helpful onboarding',
        'Helpful instructions and a friendly team made onboarding easy. I would recommend it to beginners.',
        5, 'support,ux', 0.8889014796847765),
    _SeedReview('Rude staff and slow response',
        'Staff were rude and response times were terrible. My complaint was ignored for a week.',
        1, 'support,trust', -0.9051482536448665),
    _SeedReview('Affordable and worth it',
        'Affordable plans with generous free tier. The value for money is excellent for small teams.',
        5, 'price', 0.8889014796847765),
    _SeedReview('Overpriced premium plan',
        'The premium plan is overpriced and the fee increases every year without clear value.',
        2, 'price,trust', -0.7615941559557649),
    _SeedReview('Secure and reliable payments',
        'Payments are fast, secure and reliable. The refund process was transparent and quick.',
        5, 'trust,reliability', 0.8889014796847765),
    _SeedReview('Hidden charges at checkout',
        'Hidden charges appeared at checkout and billing was unclear. I regret using this service.',
        1, 'price,trust', -0.7615941559557649),
    _SeedReview('Great user experience overall',
        'Clean screens, useful search and a smooth experience. It works well on mobile and desktop.',
        5, 'ux', 0.8232006455858832),
    _SeedReview('Slow and buggy',
        'The app is slow and buggy with constant errors. Every update seems to break something else.',
        2, 'ux,reliability', -0.6351489523872873),
    _SeedReview('Consistent quality',
        'Consistent quality, reliable service and fair pricing. It has become part of my daily routine.',
        5, 'reliability,price', 0.6351489523872873),
    _SeedReview('Delivery tracking missing',
        'My order was delayed and there was no delivery tracking. Support could not explain where it was.',
        2, 'delivery,support', -0.32151273753163434),
  ];

  /// Idempotent: returns immediately when companies already exist.
  ///
  /// All 181 rows are written with three multi-row statements inside one
  /// transaction. The previous version issued one platform-channel insert per
  /// row, which cost more than a minute on a cold Android emulator even though
  /// SQLite itself was idle between calls.
  static Future<void> seed(AppDatabase db) async {
    if (await db.countCompanies() > 0) return;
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
      final reviewBase = await maxId(tx, 'reviews');

      final userRows = <String>[
        for (var i = 0; i < _users.length; i++)
          '(${userBase + i + 1}, ${q(_users[i].email)}, '
          '${q(_users[i].passwordHash)}, ${q('venturex-demo-salt-$i')}, '
          '${q(_users[i].displayName)}, $now)',
      ];
      await tx.rawInsert(
        'INSERT INTO users '
        '(id, email, password_hash, salt, display_name, created_at) VALUES '
        '${userRows.join(', ')}',
      );

      final companyRows = <String>[
        for (var i = 0; i < _companies.length; i++)
          '(${companyBase + i + 1}, ${q(_companies[i].name)}, '
          '${q(_companies[i].name.toLowerCase())}, ${q(_companies[i].category)}, '
          '${q(_companies[i].description)}, ${q('https://${_companies[i].domain}')}, '
          '${userBase + 1}, ${now - i * 86400000})',
      ];
      await tx.rawInsert(
        'INSERT INTO companies '
        '(id, name, normalized_name, category, description, website, '
        'created_by, created_at) VALUES ${companyRows.join(', ')}',
      );

      final reviewRows = <String>[];
      var reviewNo = 0;
      for (var c = 0; c < _companies.length; c++) {
        for (var slot = 0; slot < 6; slot++) {
          final template = _templates[(c * 5 + slot) % _templates.length];
          // Spread reviews across the last 12 months so momentum trends are real.
          final timestamp =
              now - reviewNo * (365 * 86400000 ~/ _companies.length ~/ 6);
          reviewRows.add(
            '(${reviewBase + reviewNo + 1}, ${companyBase + c + 1}, '
            '${userBase + slot % _users.length + 1}, ${template.rating}, '
            '${q(template.title)}, ${q(template.text)}, ${q(template.aspects)}, '
            '${template.sentiment}, $timestamp, $timestamp, 0)',
          );
          reviewNo++;
        }
      }
      await tx.rawInsert(
        'INSERT INTO reviews '
        '(id, company_id, user_id, rating, title, text, aspects, '
        'sentiment_score, created_at, updated_at, helpful_count) VALUES '
        '${reviewRows.join(', ')}',
      );
    });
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

  /// Deterministic, database-free view of the 150 seeded reviews.
  static List<ReviewEntity> previewReviews() {
    final reviews = <ReviewEntity>[];
    var reviewNo = 0;
    for (var c = 0; c < _companies.length; c++) {
      for (var slot = 0; slot < 6; slot++) {
        final template = _templates[(c * 5 + slot) % _templates.length];
        reviews.add(ReviewEntity(
          id: reviewNo + 1,
          companyId: c + 1,
          userId: slot % _users.length + 1,
          rating: template.rating,
          title: template.title,
          text: template.text,
          aspects: template.aspects,
          sentimentScore: template.sentiment,
          createdAt: reviewNo,
          updatedAt: reviewNo,
        ));
        reviewNo++;
      }
    }
    return reviews;
  }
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
