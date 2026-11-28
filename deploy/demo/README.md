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
