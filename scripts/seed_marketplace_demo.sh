#!/usr/bin/env bash
# Add the fictional showcase to the running local demo without resetting its data.
set -euo pipefail
cd "$(dirname "$0")/.."
sed -n '/^-- BEGIN MARKETPLACE DEMO FIXTURES$/,/^-- END MARKETPLACE DEMO FIXTURES$/p' supabase/seed.sql |
  docker exec -i supabase_db_madrasa-platform psql -1 -U postgres -d postgres -v ON_ERROR_STOP=1
