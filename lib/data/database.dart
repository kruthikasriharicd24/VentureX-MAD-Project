import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:venturex/data/models.dart';

/// DAO layer over the single local SQLite file `venturex_flutter.db`.
///
/// Schema v3 adds FTS4 indices, helpful votes, an analytics cache and the
/// explainability columns written by the v2 scoring engine. The schema is
/// exported to `docs/schema/venturex_v3.sql` for review.
///
/// The filename deliberately differs from the legacy Kotlin/Compose build,
/// which also used package `com.venturex.app` with a Room database called
/// `venturex.db`. Reusing that filename made the Flutter app open a Room
/// schema, so it could never seed or authenticate correctly.
/// Schema v4 adds synthetic-data labels; v5 maps local evaluations to cloud IDs;
/// v6 persists reviewer evidence counts for plain-language score explanations.
/// v7 stores the optional city selection and dataset version metadata;
/// v8 persists the five-factor scores, explanations and confidence label;
/// v9 stores customer-validation assumptions and unit economics.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const int schemaVersion = 9;
  static const String schemaName = 'venturex_v9.sql';

  Database? _db;
  String? _customPath;

  Database get db {
    final database = _db;
    if (database == null) {
      throw StateError('AppDatabase.open() must be called first');
    }
    return database;
  }

  /// A custom path is useful for tests; the app uses the platform default.
  ///
  /// Two isolates can touch this file at once (the UI isolate and the
  /// WorkManager analytics worker). SQLite serializes writers, but a worker
  /// that wins the race can leave the other connection looking at a schema
  /// snapshot without the newest table, which surfaced as
  /// `no such table: main.review_helpful_votes` during first launch. A single
  /// short retry plus the idempotent `_ensureAuxObjects` repair heals that.
  Future<void> open({String? path}) async {
    if (_db != null && _customPath == path) return;
    await _db?.close();
    _customPath = path;
    final resolved =
        path ?? p.join(await getDatabasesPath(), 'venturex_flutter.db');
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final database = await openDatabase(
          resolved,
          version: schemaVersion,
          onConfigure: _onConfigure,
          onCreate: _create,
          onUpgrade: _upgrade,
        );
        await _ensureAuxObjects(database);
        _db = database;
        return;
      } on DatabaseException catch (error) {
        if (attempt == 1) rethrow;
        final message = error.toString();
        // Only the concurrent-open/schema race is retried; a corrupt file must
        // surface immediately instead of being looped on.
        final retryable = message.contains('no such table') ||
            message.contains('database is locked') ||
            message.contains('database_closed');
        if (!retryable) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }
  }

  /// Creates the auxiliary tables that were added after the core schema. They
  /// are idempotent, so they also repair a database created by a build whose
  /// upgrade path missed them.
  Future<void> _ensureAuxObjects(DatabaseExecutor db) async {
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_evaluations_cloud_id
      ON idea_evaluations(cloud_id) WHERE cloud_id IS NOT NULL
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS review_helpful_votes (
        review_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        PRIMARY KEY (review_id, user_id),
        FOREIGN KEY (review_id) REFERENCES reviews(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_helpful_votes_user
      ON review_helpful_votes(user_id)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS analytics_cache (
        cache_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_metadata (
        metadata_key TEXT PRIMARY KEY,
        metadata_value TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
    _customPath = null;
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    // WAL lets the WorkManager isolate read the snapshot while the UI writes
    // reviews or evaluations. Fall back silently on unusual SQLite builds.
    try {
      await db.rawQuery('PRAGMA journal_mode = WAL');
    } catch (_) {
      // The app works with the default rollback journal too.
    }
  }

  Future<void> _create(Database db, int version) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL,
        password_hash TEXT,
        salt TEXT,
        display_name TEXT,
        created_at INTEGER,
        is_synthetic INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('CREATE UNIQUE INDEX idx_users_email ON users(email)');
    batch.execute('''
      CREATE TABLE companies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        normalized_name TEXT,
        category TEXT,
        description TEXT,
        website TEXT,
        created_by INTEGER,
        created_at INTEGER
      )
    ''');
    batch.execute(
        'CREATE UNIQUE INDEX idx_companies_normalized ON companies(normalized_name)');
    batch.execute('CREATE INDEX idx_companies_category ON companies(category)');
    batch.execute(
        'CREATE INDEX idx_companies_created_at ON companies(created_at)');
    batch.execute('''
      CREATE TABLE reviews (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        company_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        rating INTEGER NOT NULL,
        title TEXT,
        text TEXT,
        aspects TEXT,
        sentiment_score REAL,
        created_at INTEGER,
        updated_at INTEGER,
        helpful_count INTEGER NOT NULL DEFAULT 0,
        is_synthetic INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_reviews_company ON reviews(company_id)');
    batch.execute('CREATE INDEX idx_reviews_user ON reviews(user_id)');
    batch.execute('CREATE INDEX idx_reviews_created_at ON reviews(created_at)');
    batch.execute(
        'CREATE UNIQUE INDEX idx_reviews_company_user ON reviews(company_id, user_id)');
    batch.execute('''
      CREATE TABLE idea_evaluations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        idea_name TEXT,
        category TEXT,
        problem_statement TEXT,
        target_audience TEXT,
        revenue_model TEXT,
        budget REAL,
        team_size INTEGER,
        selected_city TEXT NOT NULL DEFAULT '',
        market_demand REAL,
        pain_point_gap REAL,
        competition_saturation REAL,
        feasibility REAL,
        area_fit REAL NOT NULL DEFAULT 0,
        founder_readiness REAL NOT NULL DEFAULT 0,
        viability_score REAL,
        verdict TEXT,
        recommendations TEXT,
        competitors TEXT,
        painPoints TEXT,
        created_at INTEGER,
        confidence_low REAL NOT NULL DEFAULT 0,
        confidence_high REAL NOT NULL DEFAULT 100,
        stability TEXT NOT NULL DEFAULT 'Medium',
        sensitivity TEXT NOT NULL DEFAULT '',
        themes TEXT NOT NULL DEFAULT '',
        cloud_id TEXT,
        category_review_count INTEGER NOT NULL DEFAULT -1,
        negative_review_count INTEGER NOT NULL DEFAULT -1,
        factor_reasons TEXT NOT NULL DEFAULT '',
        confidence_level TEXT NOT NULL DEFAULT 'Low',
        best_fit_cities TEXT NOT NULL DEFAULT '',
        validation_data TEXT NOT NULL DEFAULT '{}',
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_evaluations_user ON idea_evaluations(user_id)');
    batch.execute(
        'CREATE INDEX idx_evaluations_created_at ON idea_evaluations(created_at)');
    await batch.commit(noResult: true);
    await _createV2Objects(db);
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE reviews ADD COLUMN helpful_count INTEGER NOT NULL DEFAULT 0');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_reviews_created_at ON reviews(created_at)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_companies_created_at ON companies(created_at)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_evaluations_created_at ON idea_evaluations(created_at)');
      await _createV2Objects(db);
      await _backfillFts(db);
    }
    if (oldVersion < 3) {
      await db.execute(
          'ALTER TABLE idea_evaluations ADD COLUMN confidence_low REAL NOT NULL DEFAULT 0');
      await db.execute(
          'ALTER TABLE idea_evaluations ADD COLUMN confidence_high REAL NOT NULL DEFAULT 100');
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN stability TEXT NOT NULL DEFAULT 'Medium'");
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN sensitivity TEXT NOT NULL DEFAULT ''");
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN themes TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 4) {
      await db.execute(
          'ALTER TABLE users ADD COLUMN is_synthetic INTEGER NOT NULL DEFAULT 0');
      await db.execute(
          'ALTER TABLE reviews ADD COLUMN is_synthetic INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE idea_evaluations ADD COLUMN cloud_id TEXT');
      await db.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_evaluations_cloud_id
        ON idea_evaluations(cloud_id) WHERE cloud_id IS NOT NULL
      ''');
    }
    if (oldVersion < 6) {
      await db.execute(
          'ALTER TABLE idea_evaluations ADD COLUMN category_review_count INTEGER NOT NULL DEFAULT -1');
      await db.execute(
          'ALTER TABLE idea_evaluations ADD COLUMN negative_review_count INTEGER NOT NULL DEFAULT -1');
    }
    if (oldVersion < 7) {
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN selected_city TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 8) {
      await db.execute(
          'ALTER TABLE idea_evaluations ADD COLUMN area_fit REAL NOT NULL DEFAULT 0');
      await db.execute(
          'ALTER TABLE idea_evaluations ADD COLUMN founder_readiness REAL NOT NULL DEFAULT 0');
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN factor_reasons TEXT NOT NULL DEFAULT ''");
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN confidence_level TEXT NOT NULL DEFAULT 'Low'");
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN best_fit_cities TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 9) {
      await db.execute(
          "ALTER TABLE idea_evaluations ADD COLUMN validation_data TEXT NOT NULL DEFAULT '{}'");
    }
    // Older builds could set the schema version before every auxiliary object
    // existed. The repair is idempotent, so it always runs on upgrade.
    await _ensureAuxObjects(db);
  }

  /// FTS is optional on unusual SQLite builds; every query has a LIKE fallback.
  Future<void> _createV2Objects(Database db) async {
    try {
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS reviews_fts
        USING fts4(review_id, title, text)
      ''');
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS companies_fts
        USING fts4(company_id, name, description, category)
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS reviews_fts_insert AFTER INSERT ON reviews
        BEGIN
          INSERT INTO reviews_fts(rowid, review_id, title, text)
          VALUES (new.id, new.id, new.title, new.text);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS reviews_fts_update AFTER UPDATE ON reviews
        BEGIN
          DELETE FROM reviews_fts WHERE rowid = old.id;
          INSERT INTO reviews_fts(rowid, review_id, title, text)
          VALUES (new.id, new.id, new.title, new.text);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS reviews_fts_delete AFTER DELETE ON reviews
        BEGIN
          DELETE FROM reviews_fts WHERE rowid = old.id;
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS companies_fts_insert AFTER INSERT ON companies
        BEGIN
          INSERT INTO companies_fts(rowid, company_id, name, description, category)
          VALUES (new.id, new.id, new.name, new.description, new.category);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS companies_fts_update AFTER UPDATE ON companies
        BEGIN
          DELETE FROM companies_fts WHERE rowid = old.id;
          INSERT INTO companies_fts(rowid, company_id, name, description, category)
          VALUES (new.id, new.id, new.name, new.description, new.category);
        END
      ''');
    } catch (_) {
      // FTS4 is unavailable: paged queries gracefully fall back to LIKE.
    }
    await _ensureAuxObjects(db);
  }

  Future<void> _backfillFts(Database db) async {
    try {
      await db.execute('''
        INSERT INTO reviews_fts(rowid, review_id, title, text)
        SELECT r.id, r.id, r.title, r.text FROM reviews r
        LEFT JOIN reviews_fts f ON f.rowid = r.id
        WHERE f.rowid IS NULL
      ''');
      await db.execute('''
        INSERT INTO companies_fts(rowid, company_id, name, description, category)
        SELECT c.id, c.id, c.name, c.description, c.category FROM companies c
        LEFT JOIN companies_fts f ON f.rowid = c.id
        WHERE f.rowid IS NULL
      ''');
    } catch (_) {
      // See _createV2Objects.
    }
  }

  Future<T> transaction<T>(Future<T> Function(DatabaseExecutor tx) action) =>
      db.transaction(action);

  Future<String?> metadata(String key) async {
    final rows = await db.query(
      'app_metadata',
      columns: ['metadata_value'],
      where: 'metadata_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['metadata_value'] as String?;
  }

  Future<void> setMetadata(String key, String value) async {
    await db.insert(
      'app_metadata',
      {'metadata_key': key, 'metadata_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- users ----------

  Future<int> insertUser(UserEntity user) =>
      db.insert('users', user.toMap()..remove('id'));

  Future<UserEntity?> findUserByEmail(String email) async {
    final rows = await db.query('users',
        where: 'email = ?', whereArgs: [email], limit: 1);
    return rows.isEmpty ? null : UserEntity.fromMap(rows.first);
  }

  Future<UserEntity?> findUserById(int id) async {
    final rows =
        await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : UserEntity.fromMap(rows.first);
  }

  Future<void> cacheAuthUser(UserEntity user) async {
    await db.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> countUsersByEmail(String email) async {
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM users WHERE lower(email) = lower(?)',
        [email]);
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> upgradeUserHash(int id, String salt, String hash) => db.update(
        'users',
        {'salt': salt, 'password_hash': hash},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> updateUserName(int id, String displayName) => db.update(
        'users',
        {'display_name': displayName},
        where: 'id = ?',
        whereArgs: [id],
      );

  // ---------- companies ----------

  Future<List<CompanyEntity>> allCompanies() async {
    final rows = await db.query('companies', orderBy: 'name ASC');
    return rows.map(CompanyEntity.fromMap).toList();
  }

  /// Windowed query used by the paged directory list.
  Future<List<CompanyEntity>> pagedCompanies({
    required int limit,
    required int offset,
    String category = 'All',
    String query = '',
  }) async {
    final needle = query.trim().toLowerCase();
    final where = <String>[];
    final args = <Object?>[];
    if (category != 'All') {
      where.add('category = ?');
      args.add(category);
    }
    if (needle.isNotEmpty) {
      where.add(
          '(lower(name) LIKE ? OR lower(description) LIKE ? OR lower(category) LIKE ?)');
      args.addAll(['%$needle%', '%$needle%', '%$needle%']);
    }
    final rows = await db.query(
      'companies',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: where.isEmpty ? null : args,
      orderBy: 'name ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(CompanyEntity.fromMap).toList();
  }

  /// FTS4 ranked search with a LIKE fallback for SQLite builds without FTS.
  Future<List<CompanyEntity>> searchCompanies(String query,
      {int limit = 50}) async {
    final match = _ftsExpression(query);
    if (match == null) return const [];
    try {
      final rows = await db.rawQuery('''
        SELECT c.* FROM companies_fts f
        JOIN companies c ON c.id = f.rowid
        WHERE companies_fts MATCH ?
        ORDER BY c.name ASC LIMIT ?
      ''', [match, limit]);
      if (rows.isNotEmpty) return rows.map(CompanyEntity.fromMap).toList();
    } catch (_) {
      // Fall through to LIKE.
    }
    final needle = query.trim().toLowerCase();
    final rows = await db.query(
      'companies',
      where:
          'lower(name) LIKE ? OR lower(description) LIKE ? OR lower(category) LIKE ?',
      whereArgs: ['%$needle%', '%$needle%', '%$needle%'],
      orderBy: 'name ASC',
      limit: limit,
    );
    return rows.map(CompanyEntity.fromMap).toList();
  }

  Future<CompanyEntity?> companyById(int id) async {
    final rows =
        await db.query('companies', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : CompanyEntity.fromMap(rows.first);
  }

  Future<CompanyEntity?> companyByNormalizedName(String name) async {
    final rows = await db.query('companies',
        where: 'normalized_name = ?', whereArgs: [name], limit: 1);
    return rows.isEmpty ? null : CompanyEntity.fromMap(rows.first);
  }

  Future<int> countCompanies() async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM companies');
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<int> insertCompany(CompanyEntity company) =>
      db.insert('companies', company.toMap()..remove('id'));

  // ---------- reviews ----------

  Future<List<ReviewEntity>> allReviews() async {
    final rows = await db.query('reviews', orderBy: 'created_at DESC');
    return rows.map(ReviewEntity.fromMap).toList();
  }

  Future<List<ReviewEntity>> pagedReviews({
    required int limit,
    required int offset,
    int? companyId,
    String query = '',
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (companyId != null) {
      where.add('company_id = ?');
      args.add(companyId);
    }
    final needle = query.trim().toLowerCase();
    if (needle.isNotEmpty) {
      where.add('(lower(title) LIKE ? OR lower(text) LIKE ?)');
      args.addAll(['%$needle%', '%$needle%']);
    }
    final rows = await db.query(
      'reviews',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: where.isEmpty ? null : args,
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(ReviewEntity.fromMap).toList();
  }

  /// FTS-backed review search, used by the directory and company detail.
  Future<List<ReviewEntity>> searchReviews(String query,
      {int limit = 50}) async {
    final match = _ftsExpression(query);
    if (match == null) return const [];
    try {
      final rows = await db.rawQuery('''
        SELECT r.* FROM reviews_fts f
        JOIN reviews r ON r.id = f.rowid
        WHERE reviews_fts MATCH ?
        ORDER BY r.created_at DESC LIMIT ?
      ''', [match, limit]);
      if (rows.isNotEmpty) return rows.map(ReviewEntity.fromMap).toList();
    } catch (_) {
      // Fall through to LIKE.
    }
    final needle = query.trim().toLowerCase();
    final rows = await db.query(
      'reviews',
      where: 'lower(title) LIKE ? OR lower(text) LIKE ?',
      whereArgs: ['%$needle%', '%$needle%'],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(ReviewEntity.fromMap).toList();
  }

  Future<List<ReviewEntity>> reviewsForCompany(int companyId) async {
    final rows = await db.query('reviews',
        where: 'company_id = ?',
        whereArgs: [companyId],
        orderBy: 'created_at DESC');
    return rows.map(ReviewEntity.fromMap).toList();
  }

  Future<ReviewEntity?> reviewById(int id) async {
    final rows =
        await db.query('reviews', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : ReviewEntity.fromMap(rows.first);
  }

  Future<int> countForUserAtCompany(int companyId, int userId,
      {int exceptId = 0}) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM reviews WHERE company_id = ? AND user_id = ? AND id != ?',
      [companyId, userId, exceptId],
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<int> insertReview(ReviewEntity review) =>
      db.insert('reviews', review.toMap()..remove('id'));

  Future<int> updateReview(ReviewEntity review) =>
      db.update('reviews', review.toMap()..remove('id'),
          where: 'id = ?', whereArgs: [review.id]);

  Future<int> deleteReview(int id, int userId) => db.delete('reviews',
      where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);

  /// Atomic helpful-vote toggle; the denormalised counter stays in sync.
  Future<bool> toggleHelpfulVote(int reviewId, int userId) async {
    return transaction((tx) async {
      final existing = await tx.query(
        'review_helpful_votes',
        where: 'review_id = ? AND user_id = ?',
        whereArgs: [reviewId, userId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await tx.delete(
          'review_helpful_votes',
          where: 'review_id = ? AND user_id = ?',
          whereArgs: [reviewId, userId],
        );
        await tx.rawUpdate('''
          UPDATE reviews SET helpful_count = MAX(0, helpful_count - 1) WHERE id = ?
        ''', [reviewId]);
        return false;
      }
      await tx.insert('review_helpful_votes', {
        'review_id': reviewId,
        'user_id': userId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      await tx.rawUpdate(
          'UPDATE reviews SET helpful_count = helpful_count + 1 WHERE id = ?',
          [reviewId]);
      return true;
    });
  }

  Future<bool> hasHelpfulVote(int reviewId, int userId) async {
    final rows = await db.query(
      'review_helpful_votes',
      where: 'review_id = ? AND user_id = ?',
      whereArgs: [reviewId, userId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  // ---------- evaluations ----------

  Future<List<EvaluationEntity>> evaluationsForUser(int userId) async {
    final rows = await db.query('idea_evaluations',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
    return rows.map(EvaluationEntity.fromMap).toList();
  }

  Future<EvaluationEntity?> evaluationById(int id) async {
    final rows = await db.query('idea_evaluations',
        where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : EvaluationEntity.fromMap(rows.first);
  }

  Future<int> insertEvaluation(EvaluationEntity entity) =>
      db.insert('idea_evaluations', entity.toMap()..remove('id'));

  Future<EvaluationEntity?> evaluationByCloudId(String cloudId) async {
    final rows = await db.query(
      'idea_evaluations',
      where: 'cloud_id = ?',
      whereArgs: [cloudId],
      limit: 1,
    );
    return rows.isEmpty ? null : EvaluationEntity.fromMap(rows.first);
  }

  Future<int> cacheCloudEvaluation(EvaluationEntity entity) async {
    final existing = await evaluationByCloudId(entity.cloudId!);
    if (existing == null) {
      return db.insert(
        'idea_evaluations',
        entity.toMap()..remove('id'),
      );
    }
    await db.update(
      'idea_evaluations',
      entity.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [existing.id],
    );
    return existing.id;
  }

  Future<int> attachCloudId(int id, int userId, String cloudId) => db.update(
        'idea_evaluations',
        {'cloud_id': cloudId},
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );

  Future<void> updateEvaluation(EvaluationEntity entity, int userId) async {
    final values = entity.toMap()..remove('id');
    final changed = await db.update(
      'idea_evaluations',
      values,
      where: 'id = ? AND user_id = ?',
      whereArgs: [entity.id, userId],
    );
    if (changed != 1) {
      throw StateError('Evaluation was not updated for its owner.');
    }
  }

  /// Re-inserts an evaluation with its original id so undo restores the exact
  /// row that was deleted rather than creating a lookalike with a new id.
  Future<int> restoreEvaluation(EvaluationEntity entity) => db.insert(
        'idea_evaluations',
        entity.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<int> deleteEvaluation(int id, int userId) =>
      db.delete('idea_evaluations',
          where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);

  // ---------- analytics cache ----------

  Future<void> writeCache(String key, Object payload) => db.insert(
        'analytics_cache',
        {
          'cache_key': key,
          'payload': jsonEncode(payload),
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<Map<String, Object?>?> readCache(String key) async {
    final rows = await db.query('analytics_cache',
        where: 'cache_key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    final decoded = jsonDecode(rows.first['payload'] as String);
    return decoded is Map ? Map<String, Object?>.from(decoded) : null;
  }

  String? _ftsExpression(String query) {
    final tokens = query
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((token) => token.length >= 2)
        .map((token) => '"${token.replaceAll('"', '""')}"*')
        .toList();
    if (tokens.isEmpty) return null;
    return tokens.join(' OR ');
  }
}
