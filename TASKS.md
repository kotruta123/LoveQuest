# Release checklist

## Implemented in the development build

- [x] Flutter Android, iOS and web projects with local guest profiles, anniversary and five navigation areas.
- [x] 210 questions, 100 challenges, 100 date ideas, 20 games and 50 achievements.
- [x] Secret handoff, daily shuffle, topic preferences, check-ins, dates, shared goals, pet and theme rewards.
- [x] Scrapbook, media, PDF, time capsules, share previews, calendar files, app lock, encrypted journals and shared backup restore.
- [x] Two-device guest questions via three manually shared codes.
- [x] Optional accounts, OAuth, QR pairing, invitation preview, partner controls, shared XP and server-side reveals.
- [x] Turn-based remote games, postcards, remote plans, local reminders, widgets and optional partner push.
- [x] Plus and seven packs, entitlement checks, download and restore flows, billing webhook and preview samples.
- [x] Offline Cupid suggestions, opt-in model routes, referrals, support, aggregate activity counts and staff dashboard.
- [x] Repeatable checks for Flutter, worker logic, SQL privileges and simultaneous partner actions.

## Before enabling live features

- [ ] Run [device checks](TESTING.md) for Android and iOS, including low storage, app upgrades, interrupted recordings, background locking, biometrics, notifications and widget signing.
- [ ] Test [accounts](AUTH.md) on an isolated hosted project with two real devices. Exercise OAuth, email delivery, blocking, partner changes, data export, deletion and recovery.
- [ ] Verify access, revocation and abuse controls for [staff](ADMIN.md), [push](NOTIFICATIONS.md) and [models](AI.md). Confirm quotas, retention, server monitoring and incident response.
- [ ] Verify [billing](MONETIZATION.md) in both store sandboxes, including partner access, restores, expiration, refunds and purchase review. Confirm final product IDs, prices, legal pages and provider limits before enabling checkout.
- [ ] Review the guest exchange protocol and all storage boundaries independently before using sensitive data. Test on devices with screen readers, dynamic type and large fonts.
- [ ] Review translations and launch markets. Reserve final bundle identifiers and validate the name with app stores and trademark counsel.
- [ ] Finalize privacy policy, terms, support address, age rating, store disclosures, artwork and release signing before submitting any build.

## Scope boundaries

The guest diary and server records are separate. There is no general-purpose conflict resolution or automatic diary sync. Audio and video are local. Paired games are turn-based. Guest chat needs manual sharing. Localized activities can fall back to English. A build, a simulated provider response and a local database test each verify different parts of the product. See [testing](TESTING.md) for how to reproduce the checks.
