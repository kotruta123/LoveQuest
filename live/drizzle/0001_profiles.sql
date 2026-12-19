CREATE TABLE site_profiles (
  owner TEXT PRIMARY KEY,
  avatar INTEGER NOT NULL CHECK (avatar BETWEEN 0 AND 11),
  locale TEXT NOT NULL
);
