#!/usr/bin/env bash
# Restore into an ephemeral, network-isolated database on the same Docker host.
set -euo pipefail
umask 077
snapshot=$(realpath "${1:?Pass a completed snapshot directory}")
(cd "$snapshot" && sha256sum --quiet -c SHA256SUMS)
image=$(cat "$snapshot/image-id")
scratch=$(docker run -d --network none --memory 512m --cpus 1 --tmpfs /tmp:rw,exec,mode=1777,size=256m --entrypoint sleep "$image" infinity)
trap 'docker rm -fv "$scratch" >/dev/null' EXIT
docker exec -i "$scratch" tar -C /etc/postgresql-custom -xzf - < "$snapshot/postgres-settings.tar.gz"
docker exec -u postgres "$scratch" initdb -U supabase_admin -A trust -D /tmp/restore >/dev/null
docker exec -u postgres "$scratch" pg_ctl -D /tmp/restore -l /tmp/restore.log -w start -o \
    "-c config_file=/etc/postgresql/postgresql.conf -c data_directory=/tmp/restore -c hba_file=/tmp/restore/pg_hba.conf -c unix_socket_directories=/tmp -c listen_addresses='' -c cron.launch_active_jobs=off -c port=5433" >/dev/null
psql=(docker exec -i "$scratch" psql -h /tmp -p 5433 -U supabase_admin -Xq -v ON_ERROR_STOP=1)
# The source cluster's bootstrap superuser owns its implicit role grants.
sed '/^CREATE ROLE supabase_admin;$/d' "$snapshot/roles.sql" | "${psql[@]}" -d postgres >/dev/null
"${psql[@]}" -d postgres -c 'CREATE DATABASE _supabase OWNER supabase_admin'
for database in postgres _supabase; do
    docker exec -i "$scratch" pg_restore -h /tmp -p 5433 -U supabase_admin --single-transaction --exit-on-error -d "$database" < "$snapshot/$database.dump"
done
"${psql[@]}" -d postgres <<'SQL'
DO $verify$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM auth.users) OR
     NOT EXISTS (SELECT 1 FROM public.guardians WHERE consent_at IS NOT NULL) OR
     NOT EXISTS (SELECT 1 FROM public.assignments WHERE ended_at IS NULL) OR
     NOT EXISTS (SELECT 1 FROM public.marks) OR
     NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='students') OR
     to_regprocedure('public.end_lesson(uuid,jsonb,jsonb,text)') IS NULL THEN
    RAISE EXCEPTION 'Restored demo data or access rules missing';
  END IF;
END
$verify$;
SQL
echo 'Restored both databases, roles, pupil relationships, marks and access policies.'
