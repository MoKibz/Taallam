#!/usr/bin/env bash
# Add the extra fictional providers and reviews used for a marketplace demo to the
# running local demo. Safe to run again: it never overwrites an existing row.
# The normal seed and the SQL tests do not include this data.
set -euo pipefail
cd "$(dirname "$0")/.."
docker exec -i supabase_db_madrasa-platform psql -U postgres -d postgres -v ON_ERROR_STOP=1 \
  < supabase/showcase_marketplace.sql
