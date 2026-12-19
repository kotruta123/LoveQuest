# Plus and individual packs

The default build is a free preview. Anyone can try a sample from each pack without creating an account. The 24 local games, six Pocket dates activities, shared diary and progress stay available if a subscription ends. There is no live checkout on web. Both stores require external accounts, product approval, merchant setup and a verified integration. No app purchase or deployment has been made.

## Catalog

| Product ID | Benefit | Type | Planning price in USD |
| --- | --- | --- | ---: |
| plus_monthly | All seven packs | Monthly auto-renewal | 5.99 |
| plus_annual | All seven packs | Annual auto-renewal | 39.99 |
| romantic_nights | Romantic Nights | One-time | 2.99 |
| deep_conversations | Deep Conversations | One-time | 3.99 |
| long_distance | Long-Distance Adventures | One-time | 3.99 |
| funny_challenges | Funny Couples Challenges | One-time | 2.99 |
| wedding_prep | Wedding Preparation | One-time | 4.99 |
| travel_adventures | Travel Adventures | One-time | 3.99 |
| escape_rooms | Mystery Escape Rooms | One-time | 4.99 |

Each paid pack has eight cards. Plus members can play all packs on either paired account while connected. Individual purchases belong to the buyer and include a text download with all cards and any puzzle solutions. Pack access is checked online on every opening. Downloaded copies cannot be recalled after refund, separation or deletion. Changing the store renewal setting does not delete data. Disconnecting a couple removes partner access without canceling the buyer’s subscription. Review the shared benefit with both stores before selling it.

## Set up a sandbox

1. Use a separate Supabase project for testing. Follow AUTH.md and DATABASE.md. Apply all migrations, including 20261213000400_billing.sql. Never expose the private schema. Test with two verified email accounts.
2. In the isolated App Store and Google Play accounts, create matching IDs. Use non-consumable products for packs, a single Apple subscription group and one auto-renewing base plan for each Google subscription. The expected periods are P1M and P1Y. Use real local prices. The app disables ambiguous SKU matches, prepaid plans, installments and products with missing prices. Optional free trials must be configured, displayed and verified by the stores. No free trial is promised in this build.
3. Connect both sandbox apps to RevenueCat with receipt validation and store server notifications. Keep purchases with the original App User ID and disable transfers across accounts. Use the opaque server-issued customer ID returned by billing_status. Never use email addresses or nicknames. Enable the webhook before test purchases. Each deployment accepts only one environment.
4. Configure the following **server-side** secrets via Supabase. Keep the service-role key and shared webhook secret out of the client, source control, screenshots, crash logs and analytics.

| Environment variable | Value |
| --- | --- |
| RC_ENVIRONMENT | SANDBOX on staging, PRODUCTION on the separate production project |
| RC_WEBHOOK_SECRET | Unique, high-entropy secret of at least 32 characters, without the Bearer prefix |
| RC_APPLE_APP_ID | RevenueCat Apple app identifier |
| RC_GOOGLE_APP_ID | RevenueCat Android app identifier |
| SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY | Supplied by the Supabase Edge runtime |

5. Deploy this function alone with `supabase functions deploy revenuecat-webhook --no-verify-jwt --project-ref YOUR_TEST_PROJECT`. The Supabase JWT gateway must be disabled for this external webhook. The function itself verifies a separate authorization header against RC_WEBHOOK_SECRET before reading events. Do not disable JWT verification across the project. In RevenueCat set the HTTPS endpoint to `https://YOUR_TEST_PROJECT.supabase.co/functions/v1/revenuecat-webhook` and configure the exact authorization value `Bearer YOUR_WEBHOOK_SECRET`.
6. Supply only **public** compile-time values to a signed native test build. Include the Supabase public URL and publishable key in AUTH.md, plus the values below. Check the privacy, cancellation, renewal and identity disclosures with legal review before enabling billing.

| Dart define | Expected value |
| --- | --- |
| ENABLE_STORE | true only when the complete test flow is configured |
| REVENUECAT_IOS_KEY | Public Apple SDK key starting with appl_ |
| REVENUECAT_ANDROID_KEY | Public Android SDK key starting with goog_ |
| BILLING_TERMS_URL | HTTPS terms page |
| BILLING_PRIVACY_URL | HTTPS privacy policy |

## Verification boundary

The SDK handles the store sheet and restore request. RevenueCat verifies receipts. A webhook authenticated by a shared bearer secret supplies the authoritative event. The function checks environment, app, store, product, UUID, purchase reference and timestamps. It sends only the needed fields to the service-only receive_purchase RPC. The database records events once and checks transaction ownership and event ordering. It computes partner access without returning the buyer’s ID to their partner. No client purchase flag, profile data or XP can create a grant.

Unsubscribing leaves the remaining paid period available. Supported provider events include renewal, expiration, billing issues with a grace expiration, subscription extension, customer-support refunds and refund reversals. Pack cancellations revoke access. Transfers, aliases, family-sharing exceptions, promotional grants and unsupported products do not create a grant. The handler does not independently query RevenueCat or recover lost webhook history. Monitor failures, reconcile delayed events and establish manual support for account deletion or unusual provider states before launch. Restore checks the current store and server records. It cannot reassign a transaction from a deleted account.

## Checks before enabling sales

- Run `flutter test test/billing_test.dart` for product selection, guest samples and mocked account verification. Run `node --test test/revenuecat_webhook.test.mjs` with Node 22 or later. The webhook suite uses a local stub. Run supabase/tests/billing.sql in a disposable database as described in DATABASE.md.
- On Apple and Google sandbox devices test purchases, pending approvals, cancellation before confirmation, localized prices, trial eligibility, restoration after reinstall, expiry, grace periods, refunds and reversals. Confirm that an unpaired third account cannot access the packs and the partner loses shared benefits after disconnection.
- Simulate missed and repeated events, offline checkout, an expired session, and store-account switching. Reconcile any ambiguous result with provider history before retrying. Monitor errors without retaining raw private payloads. Confirm the production project accepts no sandbox events and trial terms match native store sheets.
- Check current store commissions and RevenueCat and Supabase pricing against the launch budget. Keep ENABLE_STORE off until the flow has been reviewed and sandbox tests pass.
