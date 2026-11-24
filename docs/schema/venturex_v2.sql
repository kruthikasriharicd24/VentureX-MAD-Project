-- VentureX SQLite schema v2 (exported reference)
-- Generated from lib/data/database.dart. The app creates and migrates this
-- schema at runtime; this file is the reviewable, version-controlled export.

CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT NOT NULL,
  password_hash TEXT,
  salt TEXT,
  display_name TEXT,
  created_at INTEGER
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
);
CREATE INDEX idx_evaluations_user ON idea_evaluations(user_id);
CREATE INDEX idx_evaluations_created_at ON idea_evaluations(created_at);

CREATE TABLE review_helpful_votes (
  review_id INTEGER NOT NULL,
  user_id INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (review_id, user_id),
  FOREIGN KEY (review_id) REFERENCES reviews(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX idx_helpful_votes_user ON review_helpful_votes(user_id);

CREATE TABLE analytics_cache (
  cache_key TEXT PRIMARY KEY,
  payload TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE VIRTUAL TABLE reviews_fts USING fts4(review_id, title, text);
CREATE VIRTUAL TABLE companies_fts USING fts4(company_id, name, description, category);

-- FTS4 stays in sync through triggers on the base tables.
CREATE TRIGGER reviews_fts_insert AFTER INSERT ON reviews BEGIN
  INSERT INTO reviews_fts(rowid, review_id, title, text)
  VALUES (new.id, new.id, new.title, new.text);
END;
CREATE TRIGGER reviews_fts_update AFTER UPDATE ON reviews BEGIN
  DELETE FROM reviews_fts WHERE rowid = old.id;
  INSERT INTO reviews_fts(rowid, review_id, title, text)
  VALUES (new.id, new.id, new.title, new.text);
END;
CREATE TRIGGER reviews_fts_delete AFTER DELETE ON reviews BEGIN
  DELETE FROM reviews_fts WHERE rowid = old.id;
END;
CREATE TRIGGER companies_fts_insert AFTER INSERT ON companies BEGIN
  INSERT INTO companies_fts(rowid, company_id, name, description, category)
  VALUES (new.id, new.id, new.name, new.description, new.category);
END;
CREATE TRIGGER companies_fts_update AFTER UPDATE ON companies BEGIN
  DELETE FROM companies_fts WHERE rowid = old.id;
  INSERT INTO companies_fts(rowid, company_id, name, description, category)
  VALUES (new.id, new.id, new.name, new.description, new.category);
END;

-- Migration 1 -> 2:
--   ALTER TABLE reviews ADD COLUMN helpful_count INTEGER NOT NULL DEFAULT 0;
--   create v2 tables/indices/triggers above;
--   backfill reviews_fts and companies_fts from existing rows.
