#!/usr/bin/env bash
# Run as root on the dedicated demo origin.
set -euo pipefail
umask 077
root=/var/backups/madrasa-demo
db=madrasa-demo-db-1
install -d -m 700 "$root"
exec 9>"$root/.lock"
flock -w 120 9
stage=$(mktemp -d "$root/.incoming.XXXXXXXX")
trap 'rm -r -- "$stage"' EXIT
test "$(docker inspect -f '{{index .Config.Labels "com.docker.compose.project"}}' "$db")" = madrasa-demo
docker inspect -f '{{.Image}}' "$db" > "$stage/image-id"
docker exec "$db" pg_dumpall -U supabase_admin --globals-only > "$stage/roles.sql"
for database in postgres _supabase; do
    docker exec "$db" pg_dump -U supabase_admin --format=custom "$database" > "$stage/$database.dump"
    docker exec -i "$db" pg_restore --list < "$stage/$database.dump" >/dev/null
done
docker exec "$db" tar -C /etc/postgresql-custom -czf - . > "$stage/postgres-settings.tar.gz"
tar -C / --exclude=opt/madrasa-demo/stack/volumes/db/data --exclude=opt/madrasa-demo/stack/compose \
    -czf "$stage/config.tar.gz" opt/madrasa-demo/stack etc/madrasa-demo-gate \
    etc/nginx/sites-available/madrasa-demo etc/systemd/system/madrasa-demo-gate.service \
    usr/local/lib/madrasa-demo-gate var/www/madrasa-demo-landing
for archive in "$stage"/*.tar.gz; do tar -tzf "$archive" >/dev/null; done
(cd "$stage" && sha256sum *.tar.gz *.dump roles.sql image-id > SHA256SUMS)
stamp=$(date -u +%Y%m%dT%H%M%SZ)
mv -T "$stage" "$root/snapshot-$stamp"
trap - EXIT
# Only remove completed snapshots made by this script after seven days.
find "$root" -mindepth 1 -maxdepth 1 -type d -name 'snapshot-????????T??????Z' -mmin +10080 -exec rm -r -- {} +
echo "Madrasa snapshot-$stamp completed"
