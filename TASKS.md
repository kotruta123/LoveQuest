# HugShuffle 0.6 release checklist

The guest app works without a subscription, backend or external AI service. This checklist distinguishes implementation and engineering tests from production approvals.

## Implemented and locally verified

- [x] Publish the [public test](https://hugshuffle-play.honeyloach1024.chatgpt.site) with a same-origin game service. Finish all ten games with two synthetic seats, including mutual rematches. Check reactions, date invitation, acceptance and close.
- [x] Add four [games](RESEARCH06.md) to the [six earlier games](RESEARCH05.md) with one-screen and online play, bringing the total to 34 games plus six Pocket dates activities. Check legal moves, turn changes and completion.
- [x] Support eight languages in Play for two and Pocket dates. Check each board at 320 logical pixels and play a mixed Russian and Romanian session using separate browser profiles.
- [x] Upgrade a 0.5 browser diary to 0.6 and verify both answers, a memory and XP.
- [x] Exercise room chat, stickers, quick replies, opt-in presence and a simulated location with two browser contexts. Confirm stop and removal. Add room-only alerts and optional sounds.
- [x] Test a private reflection clearing, offline city search, a saved date pin and explicit street-map consent.
- [x] Connect a Supabase Free test project. Verify all 30 private tables have row-level security and no direct schema access for the anonymous or signed-in API roles. Check email registration and recovery forms separately from delivery.
- [x] Review 450 additional public App Store entries across nine products. Record [findings, limits and references](RESEARCH06.md).

- [x] Review nine comparable apps, a sample of 300 public US reviews, relationship research and service terms. Map findings to [specific activities and constraints](RESEARCH.md).
- [x] Add six Pocket dates activities with 48 public prompts, time and mood filters, matching by a private handoff, an independent exit and a two-phone card code.
- [x] Implement optional paired invitations, mutual readiness, withdrawal, clearing and expiry. Verify isolation and simultaneous actions on a local database.
- [x] Flutter Android, iOS and web projects with a shared local diary, profile setup, anniversary, themes and settings.
- [x] 210 questions, 100 challenges, 100 date ideas, 20 original pass-and-play games and 50 achievements.
- [x] Add Pocket Pairs, Pattern Relay, Secret Signals and Four in Bloom for 24 local games.
- [x] Add stars, favorites and unplayed filters. Build a two-to-five-game lineup, reorder it, resume between games, earn a daily bonus, preview results and save the lineup as a memory.
- [x] Write, fold, pass, open, react and reply to Love Notes. Require explicit confirmation to copy a note into the shared scrapbook.
- [x] Hidden reveals, check-ins, date planning and voting, goals, pet, themes, media memories, PDF, time capsules, sharing and calendar files.
- [x] Play apart by guest chat, with no server, by exchanging three codes. Verify independent clearing and offline resume between two isolated browser profiles.
- [x] Validate upgrades from both 0.2 and 0.3 to 0.4 in Chromium. Confirm an existing daily answer pair, saved memory and XP survive.
- [x] Complete the [local privacy engineering review](PRIVACY_REVIEW.md). Stream and bound backup reads, validate the diary, exclude installation-specific records and reject stale chat and journal writes.
- [x] Implement a PIN, device biometrics, separate encrypted journals, shared encrypted backups, local reminders and native widget code.
- [x] Add [accessibility and language checks](LOCALIZATION.md), reduced motion, 44 translation rows, compact layouts, large text, selected semantics and tap-target tests.
- [x] Provide an in-app Privacy & help center with account, storage and safety guidance and configurable operator contact.
- [x] Implement optional Supabase authentication, pairing, QR invites, account export and deletion, partner controls, server reveals, XP, turn-based games, photos and postcards. Test database permissions, simultaneous use and simulated client interactions.
- [x] Implement Plus, seven packs, entitlement checks, purchase restoration, individual downloads, webhook handling, sample decks and guest checkout restrictions. Validate simulated purchase events, loss of access and replay handling.
- [x] Implement offline Cupid, optional model routes, staff roles, support, referrals, activity counts and partner push. Run isolated database and worker tests.
- [x] Add [offline release checks](RELEASE.md), [repeatable guest verification](.github/workflows/verify.yml) and the [manual mobile build and launch workflow](.github/workflows/mobile.yml). See [verification](TESTING.md) for actual results.
- [x] Launch the 0.6 build on an Android emulator and iPhone simulator. Inspect both first screens and verify artifact digests.
- [x] Prepare [48 printable cards](print/Pocket-dates.pdf). Match each prompt, activity, duration and code against the app.
- [x] Add a [review checklist](tool/release_review.html) for offline planning, configuration-specific references, saved drafts and export to the release checker.
- [x] Prepare [listing and review instructions](store/LISTING.md), preview screenshots, draft [privacy](store/PRIVACY.md), [terms](store/TERMS.md) and [support and deletion](store/SUPPORT.md) materials.

## Required before a production release

- [ ] Configure authorized outbound email and Google OAuth. Exercise sign-in, account recovery, cancellation and sign-out from actual devices with permission. Verify the website identity gateway separately.
- [ ] Review invitation security, consent and abuse handling. Test a lost network during sharing, revoked location permissions, blocked street service and expiry cleanup on both platforms.

- [ ] Verify actual Android and iPhone installations, upgrade and low-storage handling, denied permissions, interrupted recordings, background locking, backup restoration, biometrics, notifications and signed widget behavior on hardware.
- [ ] Verify TalkBack and VoiceOver, including hidden content on handoff, motion, larger text and keyboard focus. Obtain an independent security review of guest exchange and device storage before handling sensitive data.
- [ ] Select launch markets, finish translation and fluent review for advertised locales, reserve identifiers, and check trademarks and confusingly similar names. Public search alone does not clear the name.
- [ ] Supply and verify the operator identity, legal basis, contact, deletion channel, privacy and terms URLs. Finish store-specific data forms, age questionnaires, encryption declarations, artwork, native screenshots and signing. Review generated evidence before submission.

## Required only for enabled online features

- [ ] Before accepting personal information, define [guest room retention](LIVE.md), schedule cleanup independently of new visits, add production rate limits and verify support and deletion procedures.

- [ ] On a dedicated staging project test two real accounts and an unrelated third account. Check a paired Pocket date, configure and verify expiry cleanup, and check email and OTP delivery, OAuth, QR links, separation and blocking, export, deletion and revoked access.
- [ ] Verify staff MFA and access revocation, actual push opt-in and delivery, model consent and limits, hosting quotas, monitoring, retention, incident response and abuse handling.
- [ ] Confirm merchant approvals, product IDs, final regional prices and policy links. Run both store sandboxes for purchases, pending states, partner access, restores, expiration, transfers and refunds. Keep checkout disabled until approval.

## Boundaries

The shared local diary is separate from server data. There is no automatic full-diary sync or cross-tab conflict resolution. Audio and videos are local. The public guest service handles ten games, temporary chat, shared pins, optional activity and short-lived location updates. Optional paired accounts include the original 20 turn-based games and the new shared Pocket dates. PD1 guest codes select a card without synchronizing the steps. The four arcade games, lineups and Love Notes run on one device. Some content falls back to English. The public test has no checkout. Production distribution needs separate approvals.
