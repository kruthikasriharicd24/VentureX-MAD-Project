-- VentureX local SQLite schema v9.
-- Supabase is authoritative for account and community data. SQLite stores
-- local evaluation history and the labelled local benchmark.

CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT NOT NULL,
  password_hash TEXT,
  salt TEXT,
  display_name TEXT,
  created_at INTEGER,
  is_synthetic INTEGER NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX idx_users_email ON users(email);

CREATE TABLE companies (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT,
  normalized_name TEXT,
  category TEXT,
  description TEXT,
  website TEXT,
  created_by INTEGER,
  created_at INTEGER
);
CREATE UNIQUE INDEX idx_companies_normalized ON companies(normalized_name);
CREATE INDEX idx_companies_category ON companies(category);
CREATE INDEX idx_companies_created_at ON companies(created_at);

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
);
CREATE INDEX idx_reviews_company ON reviews(company_id);
CREATE INDEX idx_reviews_user ON reviews(user_id);
CREATE INDEX idx_reviews_created_at ON reviews(created_at);
CREATE UNIQUE INDEX idx_reviews_company_user ON reviews(company_id, user_id);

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
);
CREATE INDEX idx_evaluations_user ON idea_evaluations(user_id);
CREATE INDEX idx_evaluations_created_at ON idea_evaluations(created_at);
CREATE UNIQUE INDEX idx_evaluations_cloud_id
  ON idea_evaluations(cloud_id) WHERE cloud_id IS NOT NULL;

CREATE VIRTUAL TABLE IF NOT EXISTS reviews_fts USING fts4(review_id, title, text);
CREATE VIRTUAL TABLE IF NOT EXISTS companies_fts
  USING fts4(company_id, name, description, category);

CREATE TABLE IF NOT EXISTS review_helpful_votes (
  review_id INTEGER NOT NULL,
  user_id INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (review_id, user_id),
  FOREIGN KEY (review_id) REFERENCES reviews(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_helpful_votes_user ON review_helpful_votes(user_id);

CREATE TABLE IF NOT EXISTS analytics_cache (
  cache_key TEXT PRIMARY KEY,
  payload TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS app_metadata (
  metadata_key TEXT PRIMARY KEY,
  metadata_value TEXT NOT NULL
);

-- v1 -> v2 adds helpful_count, FTS triggers/tables and analytics_cache.
-- v2 -> v3 adds the five idea_evaluations explainability columns above.
-- v3 -> v4 adds users.is_synthetic and reviews.is_synthetic.
-- v4 -> v5 adds cloud_id to map cached evaluations to Supabase history rows.
-- v5 -> v6 stores category and negative review counts used in score explanations.
-- v6 -> v7 stores the optional city selection and bundled dataset versions.
-- v7 -> v8 stores area/readiness scores, factor reasons, confidence and city recommendations.
-- v8 -> v9 stores validation_data (market assumptions, unit economics and survey count).
