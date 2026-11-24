import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:venturex/data/models.dart';

/// Thin DAO layer over the single local SQLite file `venturex.db`.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  String? _customPath;

  Database get db {
    final database = _db;
    if (database == null) throw StateError('AppDatabase.open() must be called first');
    return database;
  }

  /// A custom path is useful for tests; the app uses the platform default.
  Future<void> open({String? path}) async {
    if (_db != null && _customPath == path) return;
    _customPath = path;
    final resolved = path ?? p.join(await getDatabasesPath(), 'venturex.db');
    _db = await openDatabase(
      resolved,
      version: 1,
      onCreate: _create,
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
    _customPath = null;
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
        created_at INTEGER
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
    batch.execute('CREATE UNIQUE INDEX idx_companies_normalized ON companies(normalized_name)');
    batch.execute('CREATE INDEX idx_companies_category ON companies(category)');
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
        FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_reviews_company ON reviews(company_id)');
    batch.execute('CREATE INDEX idx_reviews_user ON reviews(user_id)');
    batch.execute('CREATE UNIQUE INDEX idx_reviews_company_user ON reviews(company_id, user_id)');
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
        market_demand REAL,
        pain_point_gap REAL,
        competition_saturation REAL,
        feasibility REAL,
        viability_score REAL,
        verdict TEXT,
        recommendations TEXT,
        competitors TEXT,
        painPoints TEXT,
        created_at INTEGER,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_evaluations_user ON idea_evaluations(user_id)');
    await batch.commit(noResult: true);
  }

  // ---------- users ----------

  Future<int> insertUser(UserEntity user) =>
      db.insert('users', user.toMap()..remove('id'));

  Future<UserEntity?> findUserByEmail(String email) async {
    final rows = await db.query('users', where: 'email = ?', whereArgs: [email], limit: 1);
    return rows.isEmpty ? null : UserEntity.fromMap(rows.first);
  }

  Future<UserEntity?> findUserById(int id) async {
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : UserEntity.fromMap(rows.first);
  }

  Future<int> countUsersByEmail(String email) async {
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM users WHERE lower(email) = lower(?)', [email]);
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  // ---------- companies ----------

  Future<List<CompanyEntity>> allCompanies() async {
    final rows = await db.query('companies', orderBy: 'name ASC');
    return rows.map(CompanyEntity.fromMap).toList();
  }

  Future<CompanyEntity?> companyById(int id) async {
    final rows = await db.query('companies', where: 'id = ?', whereArgs: [id], limit: 1);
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

  Future<List<ReviewEntity>> reviewsForCompany(int companyId) async {
    final rows = await db.query('reviews',
        where: 'company_id = ?', whereArgs: [companyId], orderBy: 'created_at DESC');
    return rows.map(ReviewEntity.fromMap).toList();
  }

  Future<ReviewEntity?> reviewById(int id) async {
    final rows = await db.query('reviews', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : ReviewEntity.fromMap(rows.first);
  }

  Future<int> countForUserAtCompany(int companyId, int userId, {int exceptId = 0}) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM reviews WHERE company_id = ? AND user_id = ? AND id != ?',
      [companyId, userId, exceptId],
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  Future<int> insertReview(ReviewEntity review) =>
      db.insert('reviews', review.toMap()..remove('id'));

  Future<int> updateReview(ReviewEntity review) =>
      db.update('reviews', review.toMap()..remove('id'), where: 'id = ?', whereArgs: [review.id]);

  Future<int> deleteReview(int id, int userId) =>
      db.delete('reviews', where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);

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

  Future<int> deleteEvaluation(int id, int userId) => db.delete('idea_evaluations',
      where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);
}
