import 'package:web/web.dart';

const _key = 'hs-pending-invitation';
void clearAuthAddress() {
  final uri = Uri.base;
  window.history.replaceState(null, '', '${uri.origin}${uri.path}#/connect');
}

// A same-tab OAuth redirect is the only operation that needs this handoff.
// The invite is never copied into permanent local storage or a redirect URL.
void carryInvite(String? value) {
  try {
    if (value == null) {
      window.sessionStorage.removeItem(_key);
    } else {
      final until = DateTime.now().add(const Duration(minutes: 10));
      window.sessionStorage.setItem(
        _key,
        '${until.millisecondsSinceEpoch}:$value',
      );
    }
  } catch (_) {
    /* Storage denied. Users can re-open the invite after login. */
  }
}

String? recoverInvite() {
  try {
    final parts = window.sessionStorage.getItem(_key)?.split(':');
    window.sessionStorage.removeItem(_key);
    if (parts != null &&
        parts.length == 2 &&
        (int.tryParse(parts.first) ?? 0) >
            DateTime.now().millisecondsSinceEpoch) {
      return parts.last;
    }
  } catch (_) {
    /* No previous handoff is available. */
  }
  return null;
}
