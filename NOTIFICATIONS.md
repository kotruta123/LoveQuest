# Reminders, partner push and calendar export

## Guest features

Use **Settings → Reminders & widgets** on Android or iOS. Local reminders start disabled. Turning on a category requests system permission. Daily questions, date plans, anniversaries and letters or capsules use the local time zone, quiet hours and generic previews by default. Taps route to the corresponding area. A date reminder that would arrive after the date starts is skipped. Local schedules use up to 50 requests, rebuilt when opening or saving. Android uses inexact alarms. OS permissions, power saving and focus modes affect delivery.

On any target, save a future date under Adventures, then export the date calendar. The ICS file contains one-hour private calendar blocks for upcoming local plans. Event titles, notes, partner names and locations are excluded. Review the destination calendar before sharing. This is a snapshot.

The optional home widget presents a neutral message by default and only displays a custom summary chosen by the user. The widget refreshes when the app opens or saves. Android has a native receiver. On iOS, use a WidgetKit extension with the Swift source in ios/CoupleWidget, configure the shared App Group `group.app.hugshuffle.couples` on both targets and build with `--dart-define=IOS_WIDGET=true`. Anyone with access to the screen can read its text.

## Partner alerts on two devices

Push is an optional mobile integration, disabled in the default build. It requires a configured Supabase connection, two paired authenticated accounts and administrator access to Firebase. Use a test environment first. Check current quotas and costs for Firebase, database jobs, outbound network and Edge Functions before deployment. No hosted schedule is created by the migration.

1. Apply the Supabase migrations in order through `20261213000700_push.sql`. Keep the private schema unexposed. Only the service role should execute delivery RPCs.
2. Register the Android and iOS apps using `app.hugshuffle.couples` or your own final identifier. Enable the Firebase Cloud Messaging HTTP v1 API. Follow the FlutterFire native setup instructions for each platform. Configure the iOS Push Notifications capability, signing entitlements and an APNs key in Firebase. Keep Firebase Messaging auto initialization disabled until consent. Avoid device backups of tokens or SDK state. Never commit private Apple keys, Firebase service credentials, native configuration files or Supabase secrets.
3. Build each native target with the public project settings below in addition to the Supabase options in [AUTH.md](AUTH.md). Each app has a distinct app ID. Update the iOS bundle ID in lib/alerts.dart if you change it. Missing values keep partner push disabled.

```sh
flutter run -d DEVICE_ID \
  --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=PUBLISHABLE_KEY \
  --dart-define=FIREBASE_PUSH=true \
  --dart-define=FIREBASE_PROJECT_ID=PROJECT_ID \
  --dart-define=FIREBASE_API_KEY=CLIENT_API_KEY \
  --dart-define=FIREBASE_APP_ID=PLATFORM_APP_ID \
  --dart-define=FIREBASE_SENDER_ID=SENDER_ID
```

4. Create a dedicated service account with permission to send Firebase messages only. Set Edge Function secrets `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL` and the service account's PKCS#8 PEM `FCM_PRIVATE_KEY`. Set `PUSH_CRON_SECRET` to an independent, randomly generated value of at least 32 bytes. The worker also requires server-only `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`, normally supplied by Supabase. Keep these credentials out of Flutter and browser builds.
5. Deploy the function from the Supabase project root with `supabase functions deploy partner-push --no-verify-jwt`. This endpoint implements its own scheduler-only bearer verification and rejects ordinary app JWTs. Configure a trusted scheduler to POST to `https://PROJECT_REF.supabase.co/functions/v1/partner-push` every few minutes, with `Authorization: Bearer <PUSH_CRON_SECRET>` supplied from its secret vault. The payload is ignored. Protect HTTP logs from sensitive headers and disable request body capture for token RPCs.
6. From **Connect online → Partner alerts**, explicitly allow notifications on the receiving device. Choose quiet hours in the current local zone. Matching hours disable quiet time. Refresh the registration after a token change, time zone change or 90 days. Turning alerts off everywhere revokes this account's registrations, including on lost devices. Sign-out attempts local revocation, and remains available if Firebase or the network is down.

### Delivery and privacy

The database enqueues only on new daily answers and postcards. No job is generated before opt-in. Scheduled cards wait for their delivery time. Removing a pending postcard, revoking a device, deleting a profile or disconnecting the couple cascades to the corresponding queue entries. Registrations are limited to five per user. The worker removes expired registrations and discards jobs older than 24 hours. It claims up to 20 devices per pass with locks and leases, respects each device's selected quiet hours and combines bursts into at most one send attempt per ten minutes per device. Failed requests are retried up to four total attempts. The provider may delay, duplicate or drop a notification. A successful delivery already handed to Firebase cannot be recalled.

The notification contains a fixed generic string. The provider receives the device token and routing information, with no answers, personal messages, profile names or invitation codes. Push tokens, time zones and opt-in records are stored in the private schema. The device's consent marker is separate from guest exports. Validate data retention, third-party disclosures and security rules before release.

### Verification

Run these in addition to the project's Flutter and database tests. The worker test uses a local temporary signing key and stub HTTP calls. The SQL test is transactional and must run in an isolated disposable database with the migrations installed.

```sh
flutter test test/alerts_test.dart
node --test supabase/functions/partner-push/worker.test.mjs
psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/push.sql
```

Before launch, verify on physical iOS and Android devices with permission declined and accepted, scheduled delivery, time changes, cold and warm app opens, quiet hours, revoked registrations, separation and expired accounts. No live Firebase, APNs or hosted scheduler is exercised by these automated checks.
