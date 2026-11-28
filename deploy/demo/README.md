# Hosted invitation demo

The Flutter website and native demo clients use the same Supabase and LiveKit stack. The web gate issues an eight-hour, secure invitation cookie. Native clients built with DEMO_INVITATION=true exchange the invitation at the same origin. The family and teaching workspaces each require a signed-in account.

## Prepare a fresh installation

1. Check out the official Supabase repository at c78476711ef19446886630cfdf6c2a74e3912e02. From this repository run `uv run --with PyYAML python deploy/demo/prepare.py /path/to/supabase /private/new-stack`. The output is **private**. It includes the database, signing, media and fictional-account credentials. Each new invocation creates a new identity for a fresh installation.
2. Install the generated stack into a dedicated directory on the host. Keep it owner-only and keep the generated client.env and accounts.txt on the operator's computer. The parent directory of the static site must allow the web worker to traverse it. Install the static site in a sibling directory. Use the [ingress instructions](ingress/README.md) for the independent invitation secret and web configuration.
3. Run `docker compose -f compose.json up -d` in the stack directory. Wait for healthy database, auth, edge and realtime services. Verify `auth.users` and `realtime.messages` exist in the new database. Apply the numbered migrations in order using psql with ON_ERROR_STOP inside one transaction. Run the generated seed.sql only on the new, empty demo database, then notify PostgREST to reload its schema.
4. Build the website from app with `flutter build web --release -t lib/main_demo.dart --base-href /app/ --no-web-resources-cdn --dart-define-from-file=/private/new-stack/client.env`. Serve the contents of build/web inside the gated /app/ route. Use the teacher and family links on the gated landing page in independent browser profiles.
5. Build the native clients with the same client.env plus `--dart-define=DEMO_INVITATION=true`. Use lib/main_teacher.dart for Mac and lib/main_family.dart for phones. The keys embedded in the app are the public client key and endpoint only.
6. Run the ingress regression checks, seed role checks, a complete lesson from independent clients and a cross-network media test. Check both the new student's access and the former teacher's access after a transfer. See the root README for the local regression scripts.

Loopback ports 18440 and 18441 serve the API and call signaling. Loopback port 18442 serves the invitation. LiveKit advertises UDP 18448 and TCP 18449 for negotiated media. Review the origin and port mapping before moving to another host. Public signup is disabled for the hosted demo.

## Maintenance

Back up the database, uploaded assets, access policy and private credentials before changes. Preserve the existing deployment environment when updating an installation. Copy new migrations only, apply them under transaction and validate older clients. Rebuild releases before the embedded demo public token expires (one year from preparation). The database has no public host port.

To suspend the demo, disable this site's vhost using the ingress rollback instructions, then stop only its compose project. Keep its volumes for restoration. After restoring, verify authentication, row access, shared marking and lesson completion.

## Upgrade an existing installation for server-enforced lesson closure

Back up the private stack configuration and database, then stage a private copy of its configuration and functions. Run `uv run --with PyYAML python deploy/demo/room_lifecycle.py /path/to/private/staged-stack` against that copy. The helper retains existing signing keys, passwords, volume mappings and other service settings. It adds a worker credential, room control settings and the four relevant function directories. Keep its environment and generated LiveKit file private.

After active lessons finish, apply migration `0012_media_closure.sql` to the existing database in a transaction, notify PostgREST to reload its schema, and install the staged configuration and functions. Use the following command in the dedicated stack directory.

```sh
docker compose -f compose.json up -d --no-deps --force-recreate calls functions room-sweeper
```

Check that the worker is healthy, that a teacher can start a lesson, and that closing it disconnects participants. Preserve the database and dedicated volume state during rollback. The local Mac runner in `scripts/serve_calls_local.sh` starts its own cleanup loop and uses Docker's host gateway to reach the loopback call server.

For the Apple Silicon demo built locally with Xcode 27, set `ARCHS = arm64` in a temporary Xcode build-settings file and pass its path through `XCODE_XCCONFIG_FILE` if Flutter cannot unpack both architectures. Copy the finished Mac bundle into a fresh output directory. For an ad-hoc local build, seal the outer bundle after packaging with `codesign --force --sign - --timestamp=none --entitlements app/macos/Runner/Release.entitlements "/path/to/Madrasa Teacher.app"`, then run `codesign --verify --deep --strict "/path/to/Madrasa Teacher.app"`. Store or Developer ID distribution requires its own signing configuration.

## Scheduled database backups and recovery checks

The OVH demo runs `madrasa-demo-backup.timer` daily at approximately 03:20 UTC. Its service writes an owner-only snapshot under `/var/backups/madrasa-demo/` and keeps completed snapshots for seven days. Each snapshot contains both PostgreSQL databases, global roles, database settings, the stack configuration and invitation service files. It contains credentials and belongs in private storage.

To install the recovery scripts and timer on a replacement origin, copy the files from `deploy/demo/recovery/` to `/usr/local/lib/madrasa-demo-recovery/`, install the two systemd units in `/etc/systemd/system/`, and run the following as root.

```sh
systemctl daemon-reload
systemctl start madrasa-demo-backup.service
systemctl enable --now madrasa-demo-backup.timer
systemctl list-timers madrasa-demo-backup.timer
```

Before an upgrade, start the backup service, then pass the resulting snapshot directory to `/usr/local/lib/madrasa-demo-recovery/verify-restore.sh`. The command checks the file hashes and restores roles and both databases using the recorded PostgreSQL image in an isolated container. It checks restored pupil relationships, marks and access rules. Keep that image available for recovery. Inspect the service result with `journalctl -u madrasa-demo-backup.service`.

For loss of the host, copy a completed snapshot to private storage on a separate machine. The daily timer writes to the origin disk. Recover on a separate host first, using the archived stack configuration and database settings, the recorded PostgreSQL image and the role and database restore sequence in `verify-restore.sh`. Retain the original archive until sign-in, lesson marking, family access and call closure pass on the recovered deployment. Rebuild the web bundle from its source revision, reissue the hostname certificate and restore DNS routing at cutover.

## Update a running demo from migration 0014

1. Take and verify a snapshot using the recovery procedure above. Preserve the current deployment identity, accounts and data volumes.
2. Copy migrations `0015_student_access_and_assignment_guard.sql` and `0016_device_code_reservations.sql` into the existing stack's migrations directory. Apply each pending file with `psql -X -1 -v ON_ERROR_STOP=1` as the database administrator. Reload the REST schema with `NOTIFY pgrst, 'reload schema'`.
3. Deploy the matching `supabase/functions/child-login/index.ts` into the existing functions volume and restart the Madrasa functions container. Migration 0016 retires the old consume-first RPC. The matching function reserves a code, obtains a child sign-in token and then consumes the code.
4. Install the combined Madrasa HTTP and TLS vhost from `ingress/`, validate with `nginx -t`, and reload nginx. The child-login route limits repeated attempts per client address. The origin trusts the connecting-IP header only from its configured proxy addresses.
5. Exercise the invited public lesson using separate teacher, student and parent sessions. Verify that the child code works once, the parent can see an approved update, and the room closes for every participant. Take a new snapshot when the checks finish.
