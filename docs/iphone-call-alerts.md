# iPhone pupil call alerts

The ordinary family build rings inside the open app. The optional Apple Push Notification service (APNs) setup also delivers a sound and a standard iOS alert while the iPhone is locked or the app is backgrounded. Tapping it opens Madrasa. If the invitation gate or account chooser is shown, enter as the pupil. The app checks with the backend for a current lesson before showing Answer. A notification alone cannot open a room or enable a microphone.

## Enable the iPhone build

1. In Apple Developer, enable Push Notifications for the explicit app identifier `uk.synthetiq.madrasa.madrasaPlatform`. Use a profile for that identifier and team with the APNs entitlement.
2. Build the family app using its usual hosted configuration and specify these additional Xcode build settings for Runner. The environment must match the signing profile. Development-signed devices use `development`, TestFlight and distribution use `production`.

   ```xcconfig
   MADRASA_PUSH_ENTITLEMENTS = Runner/CallAlerts.entitlements
   MADRASA_PUSH_ENVIRONMENT = development
   ```

3. Check the final signed application with `codesign -d --entitlements :- Runner.app`. Confirm that its `aps-environment` matches the environment. Install, open the pupil home, and allow alerts and sounds. Only the iOS pupil role registers.

Ordinary builds leave both settings empty and use foreground ringing without requesting notification permission.

## Enable the hosted sender

Apply migration 0021 after the existing migrations. The pupil-only `register_call_alert_device(p_token,p_environment)` RPC binds each address to its current authenticated session. The private worker polls every two seconds for unjoined online lessons started in the past minute. It checks consent, teacher assignment and the pupil's login before claiming a delivery. A failed network attempt becomes eligible again after ten seconds while the lesson is still eligible. APNs receives an immediate-expiry alert with a per-lesson collapse identifier and a localized generic message. Signing out on the server revokes the device registration.

From the **private hosted deployment directory**, copy `deploy/demo/call-alerts/worker.mjs` and `compose.yaml` into `./call-alerts/` for existing stacks. Fresh stacks prepared with `prepare.py` include them. Provide an APNs-signing private key allowed for this app at `./call-alerts/apns.p8`, readable by container UID 1000. Set private deployment environment variables `APNS_TEAM_ID` and `APNS_KEY_ID`. The worker uses the existing service-role variable for its database calls. Start only the new service.

```sh
./compose -f compose.json -f call-alerts/compose.yaml up -d --no-deps call-alerts
```

## Verify

- Run `node --test deploy/demo/call-alerts/worker.test.mjs` and the transaction-only `supabase/tests/call_alerts.sql` against a seeded local database with migration 0021.
- On a push-enabled iPhone, sign in as the fictional pupil, allow notifications, lock the screen and place a teacher call. Tap the alert and answer. Repeat after sign-out and after finishing a lesson. A stale notice must never join an ended lesson.
- Delivery depends on Apple connectivity, notification permissions and Focus settings. Android background notifications and iOS CallKit lock-screen answering are separate features. The Pixel parent can listen from its open family app.
