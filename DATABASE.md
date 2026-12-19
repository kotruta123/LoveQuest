# HugShuffle database

The one-device game runs without a server. **Play apart** uses Supabase Auth and the public PostgreSQL functions below. Online submissions stay separate from the local game, memories and XP.

## Set up a test project

1. Create a dedicated, isolated Supabase test project. The deletion function removes the caller's **entire Auth account for this project**. Never run these migrations on a project shared with another product.
2. Apply all [versioned migrations](supabase/migrations/) in ascending filename order using the Supabase CLI or run each complete file once in the SQL editor as database owner. Stop on the first error. For existing installations compare migration history and review any changed files before upgrading. The numbering skips 008.
3. Leave only the intended API schemas exposed. Never expose `hugshuffle_private`, publish its tables to Realtime, or grant app users direct access. Disable anonymous sign-ins, require email confirmation, and configure sign-in limits, abuse protection and rate limits at the gateway. Avoid logging SQL parameters, access tokens and request bodies.
4. Follow [AUTH.md](AUTH.md) for email templates, build settings, and a two-account acceptance test. Only the public URL and publishable key go into Flutter.

## Migration sequence

| File | Adds |
| --- | --- |
| [001 couples](supabase/migrations/20261213000100_couples.sql) | Private schema, profiles, pairing, daily answers, XP and subscription state |
| [002 account](supabase/migrations/20261213000200_account.sql) | Account export and deletion |
| [003 distance](supabase/migrations/20261213000300_distance.sql) | [Remote games, postcards and attachments](DISTANCE.md) and expanded export |
| [004 billing](supabase/migrations/20261213000400_billing.sql) | [Purchase events, customer IDs and packs](MONETIZATION.md) |
| [005 admin](supabase/migrations/20261213000500_admin.sql) | [Staff access](ADMIN.md), support, community content, opt-in activity, referrals and expanded export |
| [006 cupid](supabase/migrations/20261213000600_cupid.sql) | [AI usage limits and reservations](AI.md) |
| [007 push](supabase/migrations/20261213000700_push.sql) | [Device preferences and notification queue](NOTIFICATIONS.md) |
| [009 preview](supabase/migrations/20261213000900_preview.sql) | Invite preview before pairing |
| [Pocket dates](supabase/migrations/20261219000100_pocket_dates.sql) | Paired activity rooms, shared progress and viewer-specific export |

Migrations install the database objects only. Deploy each optional [Edge Function](supabase/functions/) separately following its guide. Keep service credentials server-side. Only trusted services may submit purchases, reserve AI usage, or claim and finish notification jobs. Staff use their own Auth sessions with MFA and an explicit database grant.

## Paired Pocket dates

Apply the migration after the invitation preview. Older servers omit the `pocket` field, so the client keeps the previous three paired tabs. Guest activity cards work on either configuration.

The `distance_state` and `export_my_data` wrappers add a nullable `pocket` object with a room identifier, public card index, step, caller's host and ready flags and expiry. The server stores at most one row per pair. No text, private match lists, audio or score is stored. The database owner can see which seat is ready. Neither partner can request the other person's readiness directly.

Use `change_pocket_date(expected_couple, operation, room_id, expected_step, activity)`. An invite accepts only the public card number 0–47. Other operations require the returned room ID and exact current step. Only the invited seat may join at step −1. During steps 0–3 each seat may mark itself ready, withdraw its own readiness or leave. The second distinct ready action advances once. Step 4 is complete. Either partner may clear the room. The couple lock serializes changes with separation. See [the SQL tests](supabase/tests/pocket_dates.sql).

Snapshots exclude rooms after 24 hours without a change. For physical removal schedule `select hugshuffle_private.purge_expired_dates();` as the database owner, for example once an hour. If pg_cron is enabled, run the following once and check job execution in staging.

```sql
select cron.schedule('hugshuffle-pocket-cleanup','17 * * * *',
  'select hugshuffle_private.purge_expired_dates()');
```

Do not grant this function to app roles. Without a job the expired row may persist until the next invitation or separation. Backups follow the provider's retention schedule.

## Core API contract

Member calls identify the caller from the access token. The server calculates XP. Each function uses a fixed, empty search path with schema-qualified application objects. The table owner runs these checks inside security-definer functions, which bypass RLS. Row security has no client policies and direct table and schema privileges are revoked as a separate safeguard.

| Function | Effect |
| --- | --- |
| `set_profile(display_name)` | Choose or change a 1–40 character name. A new account has no display name until this call. |
| `create_invite()` | Return a random 16-character hexadecimal bearer code once. A new invitation replaces the old one. Only its SHA-256 digest is stored. |
| `cancel_invite()` | Invalidate the caller's outstanding code. |
| `preview_invite(code)` | Return the eligible inviter’s display name or an empty object. Does not consume or reserve the invitation. Preview and redemption share a limit of 10 attempts per account per 15 minutes. |
| `join_couple(code)` | Return true on successful pairing. The first eligible person redeeming the code within 24 hours connects. Both invitations are consumed. False covers invalid, blocked, expired and throttled requests. |
| `couple_status()` | Return the two names, couple ID, shared online XP, premium flag, UTC day, zero-based question ID, answer flags, caller's text and partner's text after reveal. Unpaired callers get null shared fields and zero shared XP. |
| `submit_answer(question_id, answer, expected_couple, expected_day)` | Accept 1–1,500 characters once per member per UTC day. Supply the couple ID and day from status. A stale caller cannot submit to a new partner. Retrying the same text has no effect. Both answers together earn 10 XP once. |
| `disconnect_partner(expected_couple)` | End the current pairing and delete both partners' online answers and XP for that pairing. |
| `block_partner(expected_couple)` | Also prevent these accounts from pairing again in either direction. |
| `export_my_data()` | Return account and profile fields, the caller's submissions, moves, postcards including attachments, support correspondence, activity and consent, subscription and pack status, referral flag and shared awards. Excludes the partner's text, invite codes and access credentials. |
| `delete_my_account()` | Require a matching server session created within 10 minutes. Delete the Auth account, profile and associated state. A remaining partner becomes unpaired. |

A single row per user in `profiles` prevents concurrent membership in two couples. Unique seats limit each pairing to two people. Pairing locks both profiles in order. Answer submission and disconnection lock the couple. The primary key of `xp_transactions` ensures one award even under retries. Status uses a single snapshot and returns the other person's answer only once both have submitted for that same day. This protects remote answers against another app client. Database operators remain trusted.

Keep the first 200 questions in [catalog.dart](lib/catalog.dart) in stable order. The online question moves one position each UTC day starting with index 0 on 2026-01-01, repeating after 200 days. The client polls status while open. Expired invitation hashes stay unusable until overwritten, canceled or deleted. Answers persist until the pairing ends, including unrevealed ones. After midnight a previous answer is only available to its author via export. Previously viewed text, downloaded exports and backups cannot be recalled by the app. Configure provider retention and backup deletion before production.

## Billing boundary

The [RevenueCat webhook](supabase/functions/revenuecat-webhook/) authenticates events with a separate shared secret, checks their environment, app, store and product, then invokes the service-only `receive_purchase` RPC. This resolves the opaque customer ID, deduplicates events and routes subscription updates through `record_subscription`. The app reads `billing_status` and requests entitled content with `pack_cards`. Both members share an active subscription while paired. Separate pack purchases belong to the buyer. Account deletion removes the buyer's records without canceling store billing.

Follow [MONETIZATION.md](MONETIZATION.md) to verify sandbox purchases, renewals, refunds, restores, delayed events, separation and account deletion before accepting payments. SQL tests alone cannot establish live store or webhook operation.

## Regression tests

Run from the repository root with an owner connection to a **fresh disposable PostgreSQL 17 cluster**. The fixture creates cluster roles and mock Auth objects. Never run it against Supabase or a shared database. The migrations commit changes. Each SQL suite creates test identities, exercises permissions and rolls back its own changes. Avoid running across UTC midnight.

```sh
set -eu
: "${TEST_DATABASE_URL:?Set a connection URL for a disposable local cluster}"
psql -X "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/verification/local_fixture.sql
for migration in supabase/migrations/*.sql; do
  psql -X "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f "$migration"
done
for suite in supabase/tests/*.sql; do
  psql -X "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f "$suite"
done
```

For concurrency checks, use independent sessions. Have multiple accounts attempt the same invitation simultaneously and verify only one succeeds. Submit the two daily answers concurrently and confirm both statuses show 10 XP and the correct reveal. Disconnect from both sessions at once, verify one succeeds, then check the unpaired states. Test against the actual hosted gateway and Auth service before release. Local PostgreSQL does not validate email delivery, provider permissions, JWT issuance or network behavior.
