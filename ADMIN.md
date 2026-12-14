# HugShuffle staff dashboard

The [dashboard](admin/index.html) is a separate static site. It reads and writes through two Supabase RPCs, `staff_dashboard` and `staff_save`. Database checks apply to every request, including calls made outside the UI.

## Start in a test project

1. Follow [DATABASE.md](DATABASE.md) and enable password sign-in plus authenticator app (TOTP) enrollment and verification in Supabase Auth. Create a separate confirmed Auth account for each staff member.
2. In a deployment copy of [config.js](admin/config.js), set `projectUrl` to `https://YOUR_PROJECT_REF.supabase.co` or `http://127.0.0.1:54321`. Set `publishableKey` to the project's publishable key or legacy anonymous JWT. Everything in this directory is public to its visitors. Never include service keys, database credentials or webhook secrets.
3. For local testing run `python3 -m http.server 8080 --bind 127.0.0.1 --directory admin` from the repository root and open `http://127.0.0.1:8080`. For deployment serve only this directory over HTTPS. Restrict access to staff, preserve the content security policy, block framing with the HTTP header `Content-Security-Policy: frame-ancestors 'none'` and disable page caching. Keep third-party scripts off the site.
4. Sign in with the staff email and password. If prompted, enroll the displayed setup key in a trusted authenticator and verify the code. Keep the key out of screenshots and messages. Initial enrollment signs the user out. It grants no staff privileges.
5. As the database owner, independently verify the account holder, the exact Auth UUID and their verified TOTP factor. Run the following once in the SQL editor, replacing the placeholder and choosing the least privileged duty that fits. Use `owner` for the initial administrator. Sign in again and complete MFA.

```sql
insert into hugshuffle_private.staff (account, duty)
values ('REPLACE_WITH_VERIFIED_AUTH_UUID'::uuid, 'editor');
```

| Duty | Access in addition to Overview |
| --- | --- |
| `editor` | Create, edit, schedule and publish content. View feature switches. |
| `support` | Read the inbox, update ticket status and reply. |
| `owner` | Both roles, feature switch changes, audit log and monthly Cupid reservations. |

The database requires a matching Auth session created less than 60 minutes ago and a token with `aal2`. The dashboard keeps the token in memory, clears it after 55 minutes or on page exit and attempts local session logout. Explicitly sign out when finished. On staff departure or suspected compromise, remove the grant immediately, revoke Auth sessions and follow your account recovery process. The next staff RPC checks the grant again. Removing it cannot recall already viewed data.

```sql
delete from hugshuffle_private.staff
where account = 'REPLACE_WITH_VERIFIED_AUTH_UUID'::uuid;
```

## Operate the dashboard

- **Content** uses a slug and locale as its key. Reuse the slug for translations in English, Spanish, Portuguese, French, German or Italian. Eligible English entries provide a fallback. Enter dates in browser local time. Published entries appear from their start up to, but excluding, their end. Return an entry to draft to withdraw it. Refresh before retrying conflicting edits.
- **Features** controls the feed on its next refresh. Activities covers events, challenges, questions, dates and packs. News controls campaigns. Promotions starts disabled. Publishing a card never changes store prices or grants entitlements.
- **Inbox** shows user-submitted text without a sender ID. Treat the text as sensitive. The requester sees the saved reply on refresh. Closing a request cannot delete an account, block a member or issue a refund. Use the corresponding account or provider workflow. **Audit log** records inbox page views and successful edits, including the actor, time, action and target.
- **Overview** summarizes server records. Community activity counts include only opted-in accounts and suppress groups below five distinct participants over 30 UTC days. Disabling consent removes that account's activity. Cupid reservations include failed attempts and can differ from provider charges.

## Verify before deployment

Run [admin.sql](supabase/tests/admin.sql) with the disposable database suite. Then use separate real test accounts for each duty and one ordinary member. Confirm denial before MFA, without a grant, after grant removal and with an expired session. Check that editors cannot change switches or read tickets and support cannot publish. Publish a scheduled translation, check fallback and withdrawal in the app, exchange a test ticket, verify isolation from another member and inspect the owner's audit log.

Local SQL fixtures and a mocked Auth endpoint cannot verify hosted enrollment, token claims, session revocation, recovery, network controls or production hosting. Complete those checks against the intended test deployment before using real support data.
