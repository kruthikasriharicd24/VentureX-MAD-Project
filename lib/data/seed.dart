import 'package:venturex/core/hash.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/sentiment.dart';

/// Deterministic first-launch seed: 6 users, 25 companies, 150 reviews.
class SeedData {
  SeedData._();

  static const List<String> categories = [
    'EdTech', 'FinTech', 'Food Delivery', 'HealthTech', 'E-commerce', 'Mobility', 'SaaS'
  ];

  static const List<_SeedUser> _users = [
    _SeedUser('demo@venturex.app', 'Demo Founder', 'Demo1234'),
    _SeedUser('ava@venturex.app', 'Ava Sharma', 'Review1234'),
    _SeedUser('noah@venturex.app', 'Noah Miller', 'Review1234'),
    _SeedUser('mia@venturex.app', 'Mia Chen', 'Review1234'),
    _SeedUser('leo@venturex.app', 'Leo Martin', 'Review1234'),
    _SeedUser('zoe@venturex.app', 'Zoe Patel', 'Review1234'),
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
        5, 'price,ux'),
    _SeedReview('Too expensive for students',
        'The pricing is expensive and the subscription fee is hard to justify. Cheaper alternatives exist.',
        2, 'price'),
    _SeedReview('Smooth and reliable experience',
        'Works reliably every day and the interface is intuitive. Support answered my question quickly.',
        5, 'ux,reliability,support'),
    _SeedReview('Support never replied',
        'Support was unhelpful and ignored my ticket for days. Very frustrating experience.',
        1, 'support'),
    _SeedReview('Great support team',
        'The support team was friendly and responsive. They fixed my issue in one chat session.',
        5, 'support,ux'),
    _SeedReview('App crashes constantly',
        'The app crashes on launch and the bugs make it unusable. Very disappointing and unreliable.',
        1, 'ux,reliability'),
    _SeedReview('Fast delivery and clear tracking',
        'Delivery arrived early and tracking was accurate. Packaging was clean and the order was correct.',
        5, 'delivery,trust'),
    _SeedReview('Delivery always late',
        'Delivery was late twice and the courier never arrived on time. Tracking was missing for hours.',
        2, 'delivery'),
    _SeedReview('Trustworthy and transparent',
        'I trust this service. Payments are secure, refunds are transparent and there are no hidden charges.',
        5, 'trust,price'),
    _SeedReview('Data privacy concerns',
        'Privacy settings are unclear and my data felt exposed. I am concerned about security and hidden charges.',
        2, 'trust,price'),
    _SeedReview('Intuitive design saves time',
        'The clean design and intuitive navigation make everyday tasks quick and pleasant.',
        5, 'ux'),
    _SeedReview('Confusing interface',
        'The interface is confusing and clunky. Search is slow and I could not find basic settings.',
        2, 'ux,reliability'),
    _SeedReview('Dependable during peak hours',
        'The service stayed stable during peak hours. No downtime and the experience was smooth.',
        5, 'reliability,ux'),
    _SeedReview('Unreliable service',
        'Frequent downtime and outages make this unreliable. It failed during an important deadline.',
        1, 'reliability'),
    _SeedReview('Helpful onboarding',
        'Helpful instructions and a friendly team made onboarding easy. I would recommend it to beginners.',
        5, 'support,ux'),
    _SeedReview('Rude staff and slow response',
        'Staff were rude and response times were terrible. My complaint was ignored for a week.',
        1, 'support,trust'),
    _SeedReview('Affordable and worth it',
        'Affordable plans with generous free tier. The value for money is excellent for small teams.',
        5, 'price'),
    _SeedReview('Overpriced premium plan',
        'The premium plan is overpriced and the fee increases every year without clear value.',
        2, 'price,trust'),
    _SeedReview('Secure and reliable payments',
        'Payments are fast, secure and reliable. The refund process was transparent and quick.',
        5, 'trust,reliability'),
    _SeedReview('Hidden charges at checkout',
        'Hidden charges appeared at checkout and billing was unclear. I regret using this service.',
        1, 'price,trust'),
    _SeedReview('Great user experience overall',
        'Clean screens, useful search and a smooth experience. It works well on mobile and desktop.',
        5, 'ux'),
    _SeedReview('Slow and buggy',
        'The app is slow and buggy with constant errors. Every update seems to break something else.',
        2, 'ux,reliability'),
    _SeedReview('Consistent quality',
        'Consistent quality, reliable service and fair pricing. It has become part of my daily routine.',
        5, 'reliability,price'),
    _SeedReview('Delivery tracking missing',
        'My order was delayed and there was no delivery tracking. Support could not explain where it was.',
        2, 'delivery,support'),
  ];

  /// Idempotent: returns immediately when companies already exist.
  static Future<void> seed(AppDatabase db) async {
    if (await db.countCompanies() > 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;

    final userIds = <int>[];
    for (var i = 0; i < _users.length; i++) {
      final user = _users[i];
      final salt = 'venturex-demo-salt-$i';
      userIds.add(await db.insertUser(UserEntity(
        email: user.email,
        displayName: user.displayName,
        salt: salt,
        passwordHash: Hash.hashPassword(user.password, salt),
        createdAt: now,
      )));
    }

    final companyIds = <int>[];
    for (var i = 0; i < _companies.length; i++) {
      final company = _companies[i];
      companyIds.add(await db.insertCompany(CompanyEntity(
        name: company.name,
        normalizedName: company.name.toLowerCase(),
        category: company.category,
        description: company.description,
        website: 'https://${company.domain}',
        createdBy: userIds.first,
        createdAt: now - i * 86400000,
      )));
    }

    var reviewNo = 0;
    for (var c = 0; c < companyIds.length; c++) {
      for (var slot = 0; slot < 6; slot++) {
        final template = _templates[(c * 5 + slot) % _templates.length];
        // Spread reviews across the last 12 months so momentum trends are real.
        final timestamp =
            now - reviewNo * (365 * 86400000 ~/ _companies.length ~/ 6);
        await db.insertReview(ReviewEntity(
          companyId: companyIds[c],
          userId: userIds[slot % userIds.length],
          rating: template.rating,
          title: template.title,
          text: template.text,
          aspects: template.aspects,
          sentimentScore: SentimentScorer.score(template.text),
          createdAt: timestamp,
          updatedAt: timestamp,
        ));
        reviewNo++;
      }
    }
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
          sentimentScore: SentimentScorer.score(template.text),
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
  final String password;

  const _SeedUser(this.email, this.displayName, this.password);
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

  const _SeedReview(this.title, this.text, this.rating, this.aspects);
}
