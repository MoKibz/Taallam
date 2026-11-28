# Invited browser demo

Open [the invitation page](https://madrasa.khubaib.me/invite), enter the code supplied by the demo host, then select Teacher, Student or Parent to sign into the corresponding fictional account. The invitation lasts eight hours in that browser.

The gate runs on loopback port 18442. Nginx checks its signed cookie before serving the Flutter bundle or forwarding an API request or WebSocket upgrade. Supabase receives the caller's bearer token. Upstream services never receive the invitation cookie. The public API exposes the Auth, REST, Realtime and Functions paths used by the demo. Nginx denies Auth admin requests. Responses carry private, no-store cache directives.

## Family enrolment

The teacher copies a link from **Students → Invite a family**. The public `/family/` page opens in a fresh browser. Its fragment carries the one-time invitation. An older `/app/?view=family#/invite/…` link reaches the same form. A family app URL without an invitation fragment leads to the normal showcase gate.

The guardian signs in with the confirmed fictional account matching the invited email. The form shows the teacher’s pupil name. **Save progress** stores a partial draft. The guardian can close the browser and sign in again with the same link to continue. **Complete signup** requires the guardian’s name, pupil name and explicit consent in the chosen language. Reopening a completed link shows a receipt. New guardians who have never enrolled can use an existing confirmed login. The showcase has no outbound verification email service and an organiser must provision a guardian login for someone who has no account.

Only the enrolment page and its small form API are public. The family endpoint signs in through Supabase with the public client key and calls the three authenticated `family_signup_*` RPCs. It issues a secure, HttpOnly browser cookie scoped to `/family/` after the RPC has verified the recipient. The app, demonstration accounts, realtime and call services retain their separate invitation gate. Deploy database migration `0018_family_signup.sql` before the web form.

The public-origin browser regression is `scripts/test_hosted_family.cjs`. Generate a fresh disposable pupil named `Demo …` from the teacher interface with a unique fictional `qa.…@madrasa.test` recipient. Save that link privately. Use `MADRASA_FAMILY_LINK_FILE`, `MADRASA_FAMILY_FIXTURE_EMAIL`, `MADRASA_NODE_MODULES` (Playwright) and `MADRASA_SSH_SOCKET` (the authorised OVH SSH control socket) to run the script with Node. It creates and cleans up the fictional verified account and pupil. It checks a new browser, the teacher’s prefilled name, a saved draft, a second browser using the old link format, explicit consent, a single assignment and the completion receipt.

## Restore on a dedicated origin

These instructions assume Linux, Python 3, systemd, nginx with the HTTP auth-request module, and certbot. Run the origin commands as an administrator, from this directory. The templates use the public hostname shown above. To change it, also change the accepted form origin in `gate.py`. Use an unused hostname and confirm ownership before creating a DNS record.

1. Confirm that the API and signaling gateway listen on loopback ports 18440 and 18441. Keep 18442 free for the gate. Serve the Flutter build from `/opt/madrasa-demo/web/` with base href `/app/`. Give the nginx worker read access to the bundle and traversal of its parent directories. The application bundle may contain the public Supabase key. Keep database, signing and service-role credentials outside this directory.
2. Capture the nginx configuration and existing DNS state in a private backup. Use new, demo-specific names for the service, certificate, vhost, DNS record and web roots. The installation commands below assume these destinations are available.
3. On the operator's computer, generate the invitation in a new local file. Keep the invitation file outside the repository. Send only its SHA-256 digest to the origin over an authenticated administrative channel. The following creates that file with owner-only permissions and prints the digest.

   ```sh
   python3 - /path/to/new-private-invitation.txt <<'PY'
   import hashlib, os, secrets, sys
   invitation = secrets.token_urlsafe(25)
   fd = os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
   with os.fdopen(fd, "w") as file:
       file.write(invitation + "\n")
   print(hashlib.sha256(invitation.encode()).hexdigest())
   PY
   ```

4. Place the three seeded demo email addresses under the keys `teacher`, `student` and `parent` in the `accounts` object of a private JSON file. Include the shared demo `password` and the Supabase anonymous `public_key` as top-level fields. Install the file as `/etc/madrasa-demo-gate/demo-accounts.json` with root ownership and mode 0600. The gate uses these credentials for normal password sign-in over loopback after it verifies the browser invitation.

   On the origin, install the service and static pages. Supply the digest from step 3 when prompted. Rotate the signing key to invalidate all existing invitations' browser sessions following a compromise.

   ```sh
   install -d -m 0700 /etc/madrasa-demo-gate
   install -d -m 0755 /usr/local/lib/madrasa-demo-gate /var/www/madrasa-demo-landing /var/lib/madrasa-demo-acme
   install -d -m 0755 /var/www/madrasa-demo-family
   install -m 0644 family/index.html family/intake.js /var/www/madrasa-demo-family/
   install -m 0644 gate.py family_intake.py invite.html /usr/local/lib/madrasa-demo-gate/
   install -m 0644 index.html /var/www/madrasa-demo-landing/
   install -m 0644 madrasa-demo-gate.service /etc/systemd/system/
   (
     umask 077
     read -r digest
     test "${#digest}" -eq 64 || exit 1
     printf '%s\n' "$digest" > /etc/madrasa-demo-gate/invite.sha256
     openssl rand 48 > /etc/madrasa-demo-gate/cookie.key
   )
   systemctl daemon-reload
   systemctl enable --now madrasa-demo-gate
   curl --fail --silent http://127.0.0.1:18442/invite > /dev/null
   ```

5. Install `http.conf` as `/etc/nginx/sites-available/madrasa-demo` and enable its symlink in `sites-enabled`. Before publishing DNS, append a temporary TLS vhost that rejects handshakes for this hostname, to keep it separate from the origin's default virtual host.

   ```nginx
   server {
       listen 443 ssl;
       listen [::]:443 ssl;
       server_name madrasa.khubaib.me;
       ssl_reject_handshake on;
   }
   ```

   Validate with `nginx -t`, then reload nginx. Create a DNS-only A record for the new hostname pointing to the origin. Save its record ID privately for rollback. Confirm the authoritative response and issue the dedicated certificate using the existing approved ACME account.

   ```sh
   certbot certonly --webroot -w /var/lib/madrasa-demo-acme \
     --cert-name madrasa.khubaib.me -d madrasa.khubaib.me \
     --deploy-hook '/usr/sbin/nginx -t && /usr/bin/systemctl reload nginx'
   ```

6. Replace only the dedicated site's configuration with `http.conf` followed by `tls.conf`. This removes the temporary handshake rejection. Validate before reloading. Verify the trusted certificate and invitation page directly at the origin. Turn on Cloudflare proxying for the new record, use strict TLS origin validation for the hostname, and ensure that edge cache rules honor private responses. Keep HTTP-01 challenges reachable for renewal.
7. Verify the origin and edge using the regression check below. Confirm all three upstream ports still bind only to loopback. The conferencing service's media ports are managed separately.

## Regression check

The script uses Python's standard library. It checks the invitation form, both app links, the compiled JavaScript, REST, sign-in, admin denial, and unauthenticated WebSocket upgrades. It exercises valid, incorrect, tampered and correctly signed expired credentials. It checks private assets again after an invited fetch to detect accidental caching.

Place a copy of `test_gate.py` in an operator-only directory on the origin. Set `ORIGIN_ADMIN` to an authorized SSH destination, `ORIGIN_TEST` to its script path, `ORIGIN_IP` to the origin address and `INVITE_FILE` to the local invitation. The pipe carries only an already-expired cookie. The origin retains its key. Run both checks with shell tracing off.

```sh
set -o pipefail
ssh "$ORIGIN_ADMIN" python3 "$ORIGIN_TEST" expired-fixture --key-file /etc/madrasa-demo-gate/cookie.key |
    python3 test_gate.py check --connect-to "$ORIGIN_IP" --invite-file "$INVITE_FILE"
ssh "$ORIGIN_ADMIN" python3 "$ORIGIN_TEST" expired-fixture --key-file /etc/madrasa-demo-gate/cookie.key |
    python3 test_gate.py check --invite-file "$INVITE_FILE"
```

## Rollback

1. Verify the saved record ID, hostname and origin address, then remove only the demo DNS record. Keep the gate running while cached DNS answers expire.
2. Unlink the demo vhost in `sites-enabled`, validate nginx configuration, and reload nginx. Confirm neighboring routes against their pre-deployment results.
3. Disable and stop `madrasa-demo-gate.service`. Retain the dedicated artifacts for investigation. When permanently decommissioning, remove the dedicated cert using `certbot delete --cert-name madrasa.khubaib.me`. Manage the application, data volumes and media service through their own deployment process.
