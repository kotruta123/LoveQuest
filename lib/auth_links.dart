import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'auth_browser_stub.dart'
    if (dart.library.js_interop) 'auth_browser_web.dart';

const googleOAuth = bool.fromEnvironment('GOOGLE_OAUTH');
const appleOAuth = bool.fromEnvironment('APPLE_OAUTH');
const _site = String.fromEnvironment('APP_PUBLIC_URL');
const _configured =
    String.fromEnvironment('SUPABASE_URL') != '' &&
    String.fromEnvironment('SUPABASE_ANON_KEY') != '';
const _nativeRedirect = 'app.hugshuffle.couples://auth/callback';
final _pattern = RegExp(r'^[0-9A-F]{16}$');

// The domain comes only from the build config or current web deployment.
Uri? publicSite() {
  final current = kIsWeb ? Uri.base : null;
  final url = _site.isEmpty
      ? (current == null ? null : Uri.parse('${current.origin}${current.path}'))
      : Uri.tryParse(_site);
  if (url == null ||
      url.host.isEmpty ||
      url.hasQuery ||
      url.hasFragment ||
      url.userInfo.isNotEmpty ||
      !url.path.endsWith('/')) {
    return null;
  }
  if (url.scheme != 'https' &&
      !(url.scheme == 'http' &&
          ['localhost', '127.0.0.1'].contains(url.host))) {
    return null;
  }
  return url;
}

String? oauthRedirect() {
  if (!kIsWeb) return _nativeRedirect;
  final url = publicSite();
  if (url == null ||
      url.origin != Uri.base.origin ||
      url.path != Uri.base.path) {
    return null;
  }
  return url.replace(queryParameters: {'hs_auth': '1'}).toString();
}

bool authCallback(Uri uri, String expected) {
  final callback = Uri.parse(expected);
  return uri.replace(query: '', fragment: '').toString() ==
          callback.replace(query: '', fragment: '').toString() &&
      callback.queryParameters.entries.every(
        (e) => uri.queryParameters[e.key] == e.value,
      ) &&
      uri.fragment.isEmpty &&
      uri.userInfo.isEmpty &&
      uri.queryParametersAll['code']?.length == 1 &&
      (uri.queryParameters['code'] ?? '').isNotEmpty &&
      uri.queryParameters['code']!.length < 2048;
}

String? inviteLink(String code, {Uri? site}) {
  if (!_pattern.hasMatch(code)) return null;
  return (site ?? publicSite())
      ?.replace(fragment: '/connect?invite=$code')
      .toString();
}

String? invitationFrom(String value, {Uri? site}) {
  if (value.length > 1024) return null;
  final candidate = value.trim();
  final code = candidate.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  if (_pattern.hasMatch(code)) return code;
  final url = Uri.tryParse(candidate);
  final approved = site ?? publicSite();
  if (url == null ||
      approved == null ||
      url.userInfo.isNotEmpty ||
      url.hasQuery) {
    return null;
  }
  if (url.removeFragment() != approved) return null;
  return RegExp(
    r'^/connect\?invite=([A-F0-9]{16})$',
  ).firstMatch(url.fragment)?.group(1);
}

class ConnectionIntent {
  const ConnectionIntent({this.invite, this.oauthCode});
  final String? invite, oauthCode;
}

final pendingConnection = ValueNotifier<ConnectionIntent?>(null);

/// App-wide bridge for cold starts, running mobile apps and OAuth redirects.
/// A link can prefill the invitation field, never authorize a pairing.
class ConnectLinks extends StatefulWidget {
  const ConnectLinks({super.key, required this.child, required this.onConnect});
  final Widget child;
  final VoidCallback onConnect;
  @override
  State<ConnectLinks> createState() => _ConnectLinksState();
}

class _ConnectLinksState extends State<ConnectLinks> {
  StreamSubscription<Uri>? listener;
  @override
  void initState() {
    super.initState();
    if (!_configured) return;
    if (kIsWeb) {
      _route(Uri.base);
    } else {
      listener = AppLinks().uriLinkStream.listen(_route, onError: (_) {});
    }
  }

  void _route(Uri uri) {
    final redirect = oauthRedirect();
    final isAuth =
        (googleOAuth || appleOAuth) &&
        redirect != null &&
        authCallback(uri, redirect);
    final incoming = invitationFrom(uri.toString());
    if (!isAuth && incoming == null) return;
    final previous = isAuth ? recoverInvite() : null;
    final intent = ConnectionIntent(
      invite: incoming ?? (previous == null ? null : invitationFrom(previous)),
      oauthCode: isAuth ? uri.queryParameters['code'] : null,
    );
    if (kIsWeb) clearAuthAddress();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onConnect();
      // Let GoRouter detach a previous navigator route before delivering.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) pendingConnection.value = intent;
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    listener?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
