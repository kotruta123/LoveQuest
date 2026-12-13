# HugShuffle database

The one-device game runs without a server. **Play apart** uses Supabase Auth and the public PostgreSQL functions below. Online submissions stay separate from the local game, memories and XP.

## Set up a test project

1. Create a dedicated, isolated Supabase test project. The deletion function removes the caller's **entire Auth account for this project**. Never run these migrations on a project shared with another product.
2. In the SQL editor as the database owner, run the complete contents of [the couples migration](supabase/migrations/20261213000100_couples.sql), then [the account migration](supabase/migrations/20261213000200_account.sql). Each file is transactional and should run once. For a project managed with Supabase CLI, apply the versioned migrations through your usual migration workflow instead.
3. Leave only the intended API schemas exposed. Never expose `hugshuffle_private`, publish its tables to Realtime, or grant app users direct access. Disable anonymous sign-ins, require email confirmation, and configure sign-in limits, abuse protection and rate limits at the gateway. Avoid logging SQL parameters, access tokens and request bodies.
4. Follow [AUTH.md](AUTH.md) for email templates, build settings, and a two-account acceptance test. Only the public URL and publishable key go into Flutter.

## API contract

Authenticated calls use the user ID from the access token. No app RPC accepts a user ID or an XP amount. Each function uses a fixed, empty search path with schema-qualified application objects. The table owner runs these checks inside security-definer functions, which bypass RLS. Row security has no client policies and direct table and schema privileges are revoked as a separate safeguard.

| Function | Effect |
| --- | --- |
| `set_profile(display_name)` | Choose or change a 1–40 character name. A new account has no display name until this call. |
| `create_invite()` | Return a random 16-character hexadecimal bearer code once. A new invitation replaces the old one. Only its SHA-256 digest is stored. |
| `cancel_invite()` | Invalidate the caller's outstanding code. |
| `join_couple(code)` | Return true on successful pairing. The first eligible person redeeming the code within 24 hours connects. Both invitations are consumed. False covers invalid, blocked, expired and throttled requests. Limit of 10 requests per account per 15-minute window. |
| `couple_status()` | Return the two names, couple ID, shared online XP, premium flag, UTC day, zero-based question ID, answer flags, caller's text and partner's text after reveal. Unpaired callers get null shared fields and zero shared XP. |
| `submit_answer(question_id, answer, expected_couple, expected_day)` | Accept 1–1,500 characters once per member per UTC day. Supply the couple ID and day from status. A stale caller cannot submit to a new partner. Retrying the same text has no effect. Both answers together earn 10 XP once. |
| `disconnect_partner(expected_couple)` | End the current pairing and delete both partners' online answers and XP for that pairing. |
| `block_partner(expected_couple)` | Also prevent these accounts from pairing again in either direction. |
| `export_my_data()` | Return account and profile fields, the caller's own submissions and subscription status, and shared awards. Excludes the partner's text, invite codes and access credentials. |
| `delete_my_account()` | Require a matching server session created within 10 minutes. Delete the Auth account, profile and associated state. A remaining partner becomes unpaired. |

A single row per user in `profiles` prevents concurrent membership in two couples. Unique seats limit each pairing to two people. Pairing locks both profiles in order. Answer submission and disconnection lock the couple. The primary key of `xp_transactions` ensures one award even under retries. Status uses a single snapshot and returns the other person's answer only once both have submitted for that same day. This protects remote answers against another app client. Database operators remain trusted.

Keep the first 200 questions in [catalog.dart](lib/catalog.dart) in stable order. The online question moves one position each UTC day starting with index 0 on 2026-01-01, repeating after 200 days. The client polls status while open. Expired invitation hashes stay unusable until overwritten, canceled or deleted. Answers persist until the pairing ends, including unrevealed ones. After midnight a previous answer is only available to its author via export. Previously viewed text, downloaded exports and backups cannot be recalled by the app. Configure provider retention and backup deletion before production.

## Billing boundary

A trusted service role alone can call `record_subscription(store, purchase_id, owner_id, expires, is_revoked, provider_event_at)`. A future billing worker must verify the provider signature, app identity, product, purchase chain and account binding before recording authoritative purchase state. Supported store labels are `apple`, `google`, and `web`. Use a stable original transaction ID and the latest provider event timestamp. Expiry, revocation and stale events are checked. Both members receive the current entitlement while paired, and only the buyer retains it after separation. Account deletion removes that account's entitlement record and does not cancel the store's subscription.

There is no deployed billing worker, verified checkout, webhook or store connection. Do not accept payment until the full lifecycle is tested, including refunds, account deletion, restored purchases and store sandbox events. The online flag does not unlock offline purchases in this version.

## Regression tests

Use an isolated database where you can create temporary Auth fixtures as its owner. The SQL test runs in a transaction, switches to actual client roles, verifies permissions and data separation, then rolls back. Avoid starting the test at the UTC day boundary. On an isolated Supabase test project after migration, run only the last command below.

For an alternative, initialize a **fresh disposable PostgreSQL 17 cluster** and point `TEST_DATABASE_URL` at its empty database. The first command creates minimal test doubles for Supabase Auth. It must never be run on a live database or Supabase project.

```sh
psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/verification/local_fixture.sql
psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/20261213000100_couples.sql
psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/20261213000200_account.sql
psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/couples.sql
```

For concurrency checks, use independent sessions. Have multiple accounts attempt the same invitation simultaneously and verify only one succeeds. Submit the two daily answers concurrently and confirm both statuses show 10 XP and the correct reveal. Disconnect from both sessions at once, verify one succeeds, then check the unpaired states. Test against the actual hosted gateway and Auth service before release. Local PostgreSQL does not validate email delivery, provider permissions, JWT issuance or network behavior.
