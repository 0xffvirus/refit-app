-- The whole database of Refit 1.0.2, the last version before Dibs.
CREATE TABLE habits (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  sort_order INTEGER NOT NULL,
  created_at TEXT NOT NULL
);

CREATE TABLE habit_entries (
  id TEXT PRIMARY KEY,
  habit_id TEXT NOT NULL,
  date TEXT NOT NULL,
  completed INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX idx_habit_entries_unique ON habit_entries (habit_id, date);

CREATE TABLE daily_logs (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL UNIQUE,
  mood INTEGER NOT NULL,
  sleep_hours REAL NOT NULL
);

CREATE TABLE fitness_weeks (
  id TEXT PRIMARY KEY,
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  created_at TEXT NOT NULL
);

CREATE TABLE nutrition_entries (
  id TEXT PRIMARY KEY,
  week_id TEXT NOT NULL,
  date TEXT NOT NULL,
  calories REAL NOT NULL DEFAULT 0,
  protein REAL NOT NULL DEFAULT 0,
  carbs REAL NOT NULL DEFAULT 0,
  fat REAL NOT NULL DEFAULT 0,
  FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX idx_nutrition_unique ON nutrition_entries (week_id, date);

CREATE TABLE weight_entries (
  id TEXT PRIMARY KEY,
  week_id TEXT NOT NULL,
  date TEXT NOT NULL,
  weight REAL NOT NULL,
  FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX idx_weight_unique ON weight_entries (week_id, date);

CREATE TABLE weekly_assessments (
  id TEXT PRIMARY KEY,
  week_id TEXT NOT NULL UNIQUE,
  sleep_committed INTEGER NOT NULL DEFAULT 0,
  calories_committed INTEGER NOT NULL DEFAULT 0,
  progress TEXT NOT NULL DEFAULT 'no_progress',
  fatigue TEXT NOT NULL DEFAULT 'low',
  fluids_committed INTEGER NOT NULL DEFAULT 0,
  steps_committed INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
);

CREATE TABLE body_measurements (
  id TEXT PRIMARY KEY,
  week_id TEXT NOT NULL UNIQUE,
  chest REAL NOT NULL DEFAULT 0,
  calves REAL NOT NULL DEFAULT 0,
  waist REAL NOT NULL DEFAULT 0,
  glutes REAL NOT NULL DEFAULT 0,
  arm REAL NOT NULL DEFAULT 0,
  thigh REAL NOT NULL DEFAULT 0,
  front_photo_path TEXT,
  back_photo_path TEXT,
  FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
);

CREATE TABLE macro_targets (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  calories REAL NOT NULL DEFAULT 0,
  protein REAL NOT NULL DEFAULT 0,
  carbs REAL NOT NULL DEFAULT 0,
  fat REAL NOT NULL DEFAULT 0
);

CREATE TABLE water_goal (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  daily_goal_ml INTEGER NOT NULL DEFAULT 2500
);

CREATE TABLE water_entries (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL,
  amount_ml INTEGER NOT NULL,
  created_at TEXT NOT NULL
);

CREATE INDEX idx_water_entries_date ON water_entries (date);

CREATE TABLE step_entries (
  id TEXT PRIMARY KEY,
  week_id TEXT NOT NULL,
  date TEXT NOT NULL,
  steps INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY (week_id) REFERENCES fitness_weeks (id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX idx_step_entries_unique ON step_entries (week_id, date);

CREATE TABLE step_goal (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  daily_goal INTEGER NOT NULL DEFAULT 10000
);

CREATE TABLE user_profile (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  name TEXT,
  gender TEXT,
  age INTEGER,
  height_cm REAL,
  weight_kg REAL,
  onboarding_seen INTEGER NOT NULL DEFAULT 0
);
