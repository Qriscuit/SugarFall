CREATE TABLE IF NOT EXISTS commerce_purchases (
  token_hash TEXT PRIMARY KEY NOT NULL,
  package_name TEXT,
  product_id TEXT,
  purchase_option_id TEXT,
  status TEXT CHECK (status IN ('granted', 'denied')),
  acknowledged INTEGER NOT NULL DEFAULT 0 CHECK (acknowledged IN (0, 1)),
  first_verified_at_ms INTEGER,
  verified_at_ms INTEGER,
  reason TEXT,
  lease_id TEXT,
  lease_until_ms INTEGER NOT NULL DEFAULT 0
) STRICT;

CREATE INDEX IF NOT EXISTS commerce_provisional_leases
  ON commerce_purchases (lease_until_ms) WHERE product_id IS NULL;

CREATE TABLE IF NOT EXISTS commerce_rate_limits (
  bucket_key TEXT PRIMARY KEY NOT NULL,
  window_start_ms INTEGER NOT NULL,
  requests INTEGER NOT NULL CHECK (requests > 0)
) STRICT;
