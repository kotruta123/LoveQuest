# Play apart

## Public test in 0.6

You can play all ten live games, send messages and share places without signing in. For the public test, use fictional information.

| Choice in Account | What it does | What works today |
| --- | --- | --- |
| Website profile | Continue with ChatGPT on the hosted site. The host handles sign-in. A saved profile associates the site user ID with a sticker and language. Removing the profile only deletes that record. | The public site exposes the hosted sign-in route. Available login methods depend on the provider. No personal sign-in was used for validation. A native build opens this profile in the browser. |
| Email and password | Open the separate Supabase account flow, choose Create account or Sign in, or use Forgot your password. | The public build points to the Frankfurt test project. Email confirmation is required. The [default email service](https://supabase.com/docs/guides/auth/auth-smtp) limits delivery to project team members. Public email onboarding and recovery require an authorized SMTP provider. |
| Direct Google sign-in for paired accounts | Uses the [Google provider](https://supabase.com/docs/guides/auth/social-login/auth-google) and a registered callback. | Disabled until a Google OAuth client and redirect URLs are configured and verified. Choosing Google on a hosted sign-in screen does not create a paired account. |

For recovery, request a message and enter the code in the app. With a default recovery email, copy the unopened recovery link into that field. The app accepts only the configured HTTPS project origin, verification path and recovery token. It checks that the returned account matches the requested email. Keep the link and code private. Never put SMTP credentials or an OAuth client secret in Flutter defines, public issues or chat.

## Local builds

The default build runs without a Supabase connection. Paired profiles, paired games and online XP are separate from guest rooms and the local scrapbook. Each adult uses their own account and chooses a display name.

## Test setup

1. Create an isolated Supabase project and follow [DATABASE.md](DATABASE.md). Keep the private schema out of exposed APIs. Disable anonymous sign-ins.
2. Enable email and password sign-in and require email confirmation. The app requires at least 10 characters for new passwords. Enforce the same minimum on the server. Use a trusted Site URL and restrict redirects. Keep `{{ .ConfirmationURL }}` in the signup email. Users open the link, return to the app and sign in. Test resend as well.
3. In **Reset Password**, include `Your HugShuffle recovery code is {{ .Token }}. Enter it only in the app.` The user enters the emailed one-time code and a new password. The app verifies a recovery OTP before updating the password. A redirect alone cannot complete this flow. Set expiry and rate limits, and verify delivery with test mail capture or approved recipients. Public email delivery may require custom SMTP.
4. Copy [.env.example](.env.example) to a private working file named `.env`. Fill in `SUPABASE_URL` and `SUPABASE_ANON_KEY` with the hosted HTTPS URL and a publishable key or legacy public anon key. All Flutter defines are readable in the app bundle. Keep privileged credentials on the server. Pass the file explicitly for each run or build.

```sh
flutter run -d chrome --web-port=3000 --dart-define-from-file=.env
```

## Optional Google and Apple sign-in

Enable the chosen provider in Supabase Auth and register its Supabase callback URL with that provider, typically `https://PROJECT_REF.supabase.co/auth/v1/callback`. Store provider secrets in the provider configuration. In Supabase's redirect allowlist, add only the exact app return URLs needed by this environment.

| Target | Return URL |
| --- | --- |
| Android and iOS | `app.hugshuffle.couples://auth/callback` |
| Example web deployment | `https://example.org/hugshuffle/?hs_auth=1` |
| Local example | `http://localhost:3000/?hs_auth=1` |

Set `GOOGLE_OAUTH=true` or `APPLE_OAUTH=true` only after configuring that provider. Both default to false. The app exchanges the returned authorization code and ignores session tokens in URL fragments. Test cold and warm native returns. If changing the custom scheme, update [Dart](lib/auth_links.dart), [Android](android/app/src/main/AndroidManifest.xml), [iOS](ios/Runner/Info.plist) and the allowlist together.

Use `APP_PUBLIC_URL=https://example.org/hugshuffle/` with your own deployed web path, a trailing slash and no query, fragment or credentials. Web builds default to the current origin and path. A configured web base must match them for OAuth. Plain HTTP is accepted for localhost and 127.0.0.1 only.

## Invitations

The public base also enables links such as `https://example.org/hugshuffle/#/connect?invite=0123456789ABCDEF`. Without a base, mobile users can still share codes. A link prefills an invitation. Pasting or scanning a code on Android or iOS also supports manual confirmation. Verify the inviter's name out of band before accepting. Anyone with the code can attempt a preview or join. Preview and redemption share ten attempts per account per 15 minutes. An invitation expires after 24 hours or on replacement, cancellation or successful pairing.

Web OAuth may retain a pending invitation in same-tab session storage. Recovery removes it and accepts it only within ten minutes. Reopen the invitation if the handoff fails. The optional HTTPS `REFERRAL_URL` is a separate landing page for friend bonus codes. Those codes cannot pair accounts.

## Acceptance checks

- Run `flutter test test/auth_links_test.dart test/connect_test.dart`. Use separate devices or isolated browser profiles for real accounts. Tabs in one browser may share authentication events.
- Verify confirmation, recovery, expired codes, provider cancellation, invalid callbacks and sign-out. Check QR scanning, denied camera access, preview, cancellation, code reuse and simultaneous redemption. A process restart or reload loses the app's in-memory session. Backgrounding can leave it active. Sign out before sharing a device.
- Verify that the first daily answer stays absent from the partner's `couple_status` response until both submit. Check both answers and a single 10 XP award. The question changes at midnight UTC. Pull to refresh or wait for the next poll.
- Check **Online account & privacy** for an export without the partner's private answers. Use disposable accounts for disconnect, blocking and account deletion. Deletion requires a session created within ten minutes. Verify that local progress survives.

Hosted email, real OAuth callbacks, device permissions and deployment-specific privacy controls need separate staging checks. Review [SECURITY.md](SECURITY.md) and [COSTS.md](COSTS.md) before opening registration.
