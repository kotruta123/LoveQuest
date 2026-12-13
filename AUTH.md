# Play apart

The default build uses one device and makes no Supabase connection. The optional **Play apart** screen lets two adults use separate email accounts, pair by code and answer the same daily question. Online accounts and XP are separate from local profiles, games and memories. Each person chooses a display name before connecting. Editing that name has no effect on the local profile.

## Configure a test project

1. Use an isolated Supabase project. Apply the SQL migrations in `supabase/migrations` in order, following [DATABASE.md](DATABASE.md). Keep the private schema out of the API's exposed schemas.
2. Enable the Email provider and email confirmation in Supabase Auth. Set the Site URL to a page you control and restrict allowed redirects. The confirmation template should contain `{{ .ConfirmationURL }}`. After opening the link in their browser, users return to HugShuffle to sign in. The app does not accept session tokens from URL parameters.
3. Edit the **Reset Password** email template to include `{{ .Token }}`, for example `Your HugShuffle recovery code is {{ .Token }}. Enter it only in the app.` The recovery flow expects this code, rather than a redirect. Check the sender, expiration times, rate limits and email delivery for your project. A hosted provider's default SMTP service may restrict recipients to project team members. Use authorized test addresses or local Supabase mail capture for development.
4. Build with the project URL and **publishable** key. An older public anon key also works. Both strings are embedded in the client. Never supply a secret or service-role key. Use HTTPS for all hosted projects.

```sh
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

Use the same defines for web, Android and iOS release builds. Configure outbound internet permissions in the native build. Optional online access should stay disabled until you have checked your own backend, privacy disclosures, rate limiting, email delivery and support process.

## Test with two people

- Open Play apart on two devices or in isolated browser profiles. Normal tabs of the same browser can share authentication events. Register two test accounts, confirm each email and sign in. Try password recovery on one of them.
- Choose a display name on each device. Create a single-use invitation on the first. Share it privately and enter it on the second. Check cancellation, expiry, a wrong code and attempts to reuse the same invitation.
- Verify both display names. If you see someone unexpected, disconnect immediately. Invitations expire after 24 hours. Requesting a new code invalidates the old one. Anyone holding the code can attempt to join. The first eligible account to use it connects to the inviter.
- Send an answer on the first device and inspect the second device's `couple_status` response. The partner's text should be null. Respond on the second device and confirm both answers appear on both screens with 10 shared XP awarded once. Pull down for immediate refresh or wait for the next poll, normally 15 seconds while paired and viewing this screen. The question changes at midnight UTC.
- Open **Online account & privacy** and verify the JSON export excludes the partner's private answers. Use disposable accounts to test disconnect, permanent blocking and deletion. Deleting an online account requires a sign-in in the last ten minutes.
- Confirm local progress stays on its original device through these operations. Explicitly sign out before handing over your device. A process restart or page reload ends this client's memory-only session. Moving it to the background may leave the session available.

## Privacy and costs

Supabase receives email credentials for authentication, the confirmed display name, invitations, pairing, online answers and related account records. The server enforces reveal rules. This is not end-to-end encryption. Profile names and answers may be visible to trusted project operators with database privileges. Do not collect request payloads, credentials or answer text in analytics or logs.

The app keeps online answers in memory for display and never inserts them in the local scrapbook. Disconnecting removes the shared online space for both partners. It cannot recall previously viewed text, screenshots, copied exports or stored backups. Clipboard contents may sync across devices. Deleting local data and deleting an online account are separate operations. Store subscription cancellation is also separate.

Free tiers have quotas. Monitor database operations, egress and email deliveries. Polling every 15 seconds can consume around 240 requests per open paired screen per hour. No paid service is activated by the client.
