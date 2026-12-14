import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/auth_links.dart';

void main() {
  final site = Uri.parse('https://example.test/hug/');
  const code = '0102030405060708';
  test('Invitation is fragment-only and bound to the approved website', () {
    final link = inviteLink(code, site: site)!;
    expect(link, 'https://example.test/hug/#/connect?invite=$code');
    expect(Uri.parse(link).hasQuery, false);
    expect(invitationFrom(link, site: site), code);
    expect(invitationFrom('0102-0304-0506-0708'), code);
    for (final invalid in [
      'https://example.test.evil/hug/#/connect?invite=$code',
      'https://example.test/#/connect?invite=$code',
      'https://example.test/hug/?invite=$code',
      'javascript:alert(1)',
      '$link&other=token',
      'https://a@example.test/hug/#/connect?invite=$code',
      '001',
      'not a link',
    ]) {
      expect(invitationFrom(invalid, site: site), isNull, reason: invalid);
    }
  });
  test('OAuth callback accepts only PKCE codes on the configured redirect', () {
    const native = 'app.hugshuffle.couples://auth/callback';
    const web = 'https://example.test/hug/?hs_auth=1';
    expect(authCallback(Uri.parse('$native?code=abc'), native), isTrue);
    expect(authCallback(Uri.parse('$web&code=abc'), web), isTrue);
    for (final invalid in [
      '$native?code=a&code=b',
      '$native/#access_token=a',
      '$native?code=a#access_token=x',
      'app.hugshuffle.couples://another/callback?code=abc',
      'http://example.test/hug/?hs_auth=1&code=a',
      'https://example.test/hug/?code=a',
      'https://example.test/hug/?hs_auth=1&code=',
    ]) {
      expect(
        authCallback(
          Uri.parse(invalid),
          invalid.startsWith('http') ? web : native,
        ),
        isFalse,
      );
    }
  });
}
