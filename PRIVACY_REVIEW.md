# Local privacy review

This engineering review covers the guest exchange, PIN gate, private journal and shared backup code in [letter_exchange.dart](lib/letter_exchange.dart), [play_by_chat.dart](lib/play_by_chat.dart) and [privacy.dart](lib/privacy.dart). It uses synthetic data. Independent cryptography and device reviews remain open.

## Findings and changes

- The file picker loaded an entire backup before checking its size. Restore now streams the file, enforces 32 MiB on the bytes read and validates diary fields before asking to replace the local copy. Invalid dates, missing answers, broken Base64 attachments and invalid indexes could otherwise cause errors when opening screens. Legacy title-only memories receive an empty body.
- Encrypted shared backups exclude device permissions, PIN settings, journal records, the active chat round, partner alert ownership and online draft keys in both directions. Shared notes, both players’ answers, attachments and sealed capsules remain readable to anyone with the backup and its passphrase.
- An older screen could overwrite a newer round or journal. The app checks the current local record before saving or clearing. A journal creation interrupted by backgrounding now expires before the write. Saved reply and reveal lengths are checked against the local UTF-8 answer. Sensitive fields ask supported keyboards to disable personalized learning.

## Verification and remaining risks

Run from the repository root after dependency setup.

```sh
flutter test --no-pub -j 1 test/exchange_safety_test.dart test/privacy_test.dart test/letter_exchange_test.dart test/play_by_chat_test.dart
```

The invitation discloses the question. Codes cannot authenticate people, and the initiator can withhold the reveal. Use one trusted conversation. The active round contains readable answers and temporary secrets. Clearing it leaves external chat, clipboard and possible storage copies. The PIN guards the interface. Use one browser tab per device because stale checks cannot enforce cross-tab consistency.

Before release, verify backup round trips, rejected files, insufficient space, biometric and picker interruptions, app switcher previews, clipboard behavior and data erasure on target devices. Review OS backup settings and have an independent specialist assess the exchange and local storage. See [Security](SECURITY.md) for online services and other boundaries.
