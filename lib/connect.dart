import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_browser_stub.dart'
    if (dart.library.js_interop) 'auth_browser_web.dart';
import 'auth_links.dart';
import 'alerts.dart';
import 'billing.dart';
import 'catalog.dart';
import 'cloud_cupid.dart';
import 'community.dart';
import 'distance.dart';
import 'invitation.dart';
import 'play_by_chat.dart';
import 'languages.dart';

export 'auth_links.dart' show ConnectLinks;

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_ANON_KEY');
const _configured = _url != '' && _key != '';

Future<void> _forgetDevice(SupabaseClient client) async {
  try {
    await forgetPush(client).timeout(const Duration(seconds: 6));
  } catch (_) {
    // An unavailable push provider must never lock someone into an account.
  }
}

enum _Page { login, register, confirm, requestReset, reset }

/// The online space has independent accounts, XP and questions. We never sync
/// this device's offline history, guest profile or memories to a new account.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({
    super.key,
    required this.name,
    this.authFirst = false,
    this.register = false,
  }) : _testClient = null;

  @visibleForTesting
  const ConnectScreen.testing({
    super.key,
    required this.name,
    required SupabaseClient client,
  }) : authFirst = false,
       register = false,
       _testClient = client;
  final bool authFirst, register;
  final SupabaseClient? _testClient;
  final String name;

  static Future<Supabase>? _connection;

  static Future<void> signOut() async {
    final connection = _connection;
    if (connection == null) return;
    final client = (await connection).client;
    final auth = client.auth;
    if (auth.currentSession != null) {
      await _forgetDevice(client);
      await auth.signOut(scope: SignOutScope.local);
    }
  }

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen>
    with WidgetsBindingObserver {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _token = TextEditingController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _answer = TextEditingController();
  SupabaseClient? _client;
  StreamSubscription<AuthState>? _authChanges;
  String? _activeUser;
  Map<String, dynamic>? _status;
  String? _error;
  String? _invitation;
  String? _pendingInvite;
  String? _message;
  bool _busy = false;
  bool _polling = false;
  bool _foreground = true;
  bool _showPassword = false;
  bool _editing = false;
  bool get _available => _configured || widget._testClient != null;
  int _version = 0;
  Timer? _timer;
  _Page _page = _Page.login;

  @override
  void initState() {
    super.initState();
    if (widget.register) _page = _Page.register;
    if (!_available) return;
    WidgetsBinding.instance.addObserver(this);
    pendingConnection.addListener(_handleConnection);
    _run(_start);
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _poll());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _poll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pendingConnection.removeListener(_handleConnection);
    _timer?.cancel();
    _authChanges?.cancel();
    for (final field in [_email, _password, _token, _name, _code, _answer]) {
      field.dispose();
    }
    super.dispose();
  }

  void _handleConnection() {
    if (!mounted ||
        _busy ||
        pendingConnection.value == null ||
        _client == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final intent = pendingConnection.value!;
    pendingConnection.value = null;
    _run(() async {
      if (intent.invite != null && _status?['couple_id'] == null) {
        _pendingInvite = intent.invite;
        _code.text = _pendingInvite!;
      }
      if (intent.oauthCode != null && _client!.auth.currentUser == null) {
        try {
          await _client!.auth.exchangeCodeForSession(intent.oauthCode!);
        } on AuthException {
          _error =
              'The sign-in link could not be verified. Start sign-in again on this device.';
          return;
        }
        if (!mounted) return;
        _go(_Page.login);
        _resetOnlineFields(keepInvitation: true);
        await _refresh();
      }
    });
  }

  Future<void> _oauth(OAuthProvider provider) async {
    final redirect = oauthRedirect();
    if (redirect == null) {
      _error = 'Check the app’s secure public URL before signing in.';
      return;
    }
    if (!await _confirm(
      'Continue with ${provider == OAuthProvider.google ? 'Google' : 'Apple'}?',
      'I’m 18 or older. This will open the provider and use my account details to sign in or create my HugShuffle account through Supabase.',
      'Continue',
      allowGuest: true,
    )) {
      return;
    }
    carryInvite(_pendingInvite);
    final started = await _client!.auth.signInWithOAuth(
      provider,
      redirectTo: redirect,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
    if (!started) {
      carryInvite(null);
      _error = 'Could not start sign-in on this device.';
    }
  }

  Future<void> _start() async {
    try {
      _client =
          widget._testClient ??
          (await (ConnectScreen._connection ??= Supabase.initialize(
            url: _url,
            publishableKey: _key,
            debug: false,
            authOptions: const FlutterAuthClientOptions(
              localStorage: EmptyLocalStorage(),
              detectSessionInUri: false,
            ),
          ))).client;
      if (!mounted) return;
      _activeUser = _client!.auth.currentUser?.id;
      _authChanges ??= _client!.auth.onAuthStateChange.listen(
        (event) {
          if (!mounted) return;
          final user = _client!.auth.currentUser?.id;
          if (_activeUser == user) return;
          final previous = _activeUser;
          _activeUser = user;
          // The web SDK can receive a sign-out or another login from a second
          // tab. Clear drafts and revealed answers before rendering that account.
          if (previous != null || !_busy) {
            _version++;
            _resetOnlineFields();
            _go(_Page.login);
          }
        },
        onError: (_) {
          if (mounted) {
            setState(
              () => _error = 'Session interrupted. Please sign in again.',
            );
          }
        },
      );
    } catch (_) {
      ConnectScreen._connection = null;
      rethrow;
    }
    if (_client!.auth.currentUser != null) await _refresh();
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy || !mounted) return;
    _version++;
    setState(() {
      _busy = true;
      _error = _message = null;
    });
    try {
      await work();
    } on AuthException catch (e) {
      _error = switch (e.code) {
        'invalid_credentials' => 'Check your email and password.',
        'otp_expired' => 'Check the code and try again.',
        _ => e.message,
      };
    } on PostgrestException catch (e) {
      _error = e.code == 'P0001'
          ? e.message
          : 'Unable to save changes. Refresh and try again.';
    } catch (_) {
      _error =
          'Couldn’t reach the online space. Check your connection and try again.';
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (pendingConnection.value != null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _handleConnection(),
          );
        }
        final notice = _error ?? _message;
        if (notice != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(context.tr(notice))));
        }
      }
    }
  }

  Future<void> _poll() async {
    if (_busy ||
        _polling ||
        !_foreground ||
        !mounted ||
        _editing ||
        _status == null ||
        _client?.auth.currentUser == null ||
        ModalRoute.of(context)?.isCurrent != true ||
        (_invitation == null && _status?['couple_id'] == null)) {
      return;
    }
    _polling = true;
    final version = _version;
    try {
      await _refresh();
    } catch (_) {
      if (mounted && version == _version) {
        setState(() => _error = 'Updates paused. Pull down to refresh.');
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _refresh() async {
    final version = _version;
    final user = _client!.auth.currentUser?.id;
    final next = await _client!.rpc<Map<String, dynamic>>('couple_status');
    // A manual action or sign-out invalidates an earlier poll.
    if (!mounted ||
        _version != version ||
        user != _client!.auth.currentUser?.id) {
      return;
    }
    setState(() {
      if (_status?['day'] != next['day'] ||
          _status?['couple_id'] != next['couple_id'] ||
          next['answered'] == true) {
        _answer.clear();
      }
      if (_status == null || _status?['display_name'] != next['display_name']) {
        _name.text = next['display_name'] as String? ?? widget.name;
      }
      if (next['couple_id'] != null) {
        _code.clear();
        _pendingInvite = _invitation = null;
      }
      _status = next;
      _error = null;
    });
  }

  void _go(_Page page) {
    setState(() {
      _page = page;
      _token.clear();
      _password.clear();
      _showPassword = false;
      _message = _error = null;
    });
  }

  Future<void> _authenticate() async {
    final auth = _client!.auth;
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@')) {
      _error = 'Enter your email address.';
      return;
    }
    if ((_page == _Page.register || _page == _Page.reset) &&
        password.length < 10) {
      _error = 'Choose a password with at least 10 characters.';
      return;
    }
    switch (_page) {
      case _Page.register:
        final result = await auth.signUp(email: email, password: password);
        if (!mounted) return;
        if (result.session == null) {
          _go(_Page.confirm);
          return;
        }
      case _Page.login:
      case _Page.confirm:
        try {
          await auth.signInWithPassword(email: email, password: password);
        } on AuthException catch (e) {
          if (mounted && e.code == 'email_not_confirmed') {
            _go(_Page.confirm);
          }
          rethrow;
        }
      case _Page.requestReset:
        await auth.resetPasswordForEmail(email);
        if (mounted) _go(_Page.reset);
        return;
      case _Page.reset:
        final pasted = _token.text.trim();
        if (pasted.startsWith('https://')) {
          final link = Uri.tryParse(pasted);
          if (link == null ||
              link.host.isEmpty ||
              link.origin != Uri.parse(_url).origin ||
              link.path != '/auth/v1/verify' ||
              link.queryParameters['type'] != 'recovery' ||
              (link.queryParameters['token'] ?? '').isEmpty) {
            _error = 'Check the link and try again.';
            return;
          }
          final result = await auth.verifyOTP(
            type: OtpType.recovery,
            tokenHash: link.queryParameters['token'],
          );
          if (result.user?.email?.toLowerCase() != email.toLowerCase()) {
            await auth.signOut(scope: SignOutScope.local);
            _error = 'Use the same email address as the recovery request.';
            return;
          }
        } else {
          await auth.verifyOTP(
            email: email,
            token: _token.text.trim(),
            type: OtpType.recovery,
          );
        }
        try {
          await auth.updateUser(UserAttributes(password: password));
        } catch (_) {
          await auth.signOut(scope: SignOutScope.local);
          rethrow;
        }
    }
    if (!mounted) return;
    _go(_Page.login);
    _resetOnlineFields(keepInvitation: true);
    await _refresh();
  }

  void _resetOnlineFields({bool keepInvitation = false}) {
    _status = null;
    _invitation = null;
    _editing = false;
    for (final field in [_name, _answer, _email, _code]) {
      field.clear();
    }
    if (keepInvitation && _pendingInvite != null) {
      _code.text = _pendingInvite!;
    } else {
      _pendingInvite = null;
      carryInvite(null);
    }
  }

  Future<void> _logout() async {
    try {
      await _forgetDevice(_client!);
      await _client!.auth.signOut(scope: SignOutScope.local);
    } finally {
      if (mounted) {
        _go(_Page.login);
        _resetOnlineFields();
      }
    }
  }

  Future<void> _deleteAccount() async {
    if (!await _confirm(
      'Delete your online account?',
      'This permanently removes your account and both partners’ online answers, messages, plans, games, shared photos and XP. Offline data stays on this device. Cancel any store subscription separately. Sign in within the last 10 minutes to confirm. This cannot be undone.',
      'Delete permanently',
    )) {
      return;
    }
    await _run(() async {
      await _client!.rpc('delete_my_account');
      await _logout();
      _message = 'Your online account was deleted.';
    });
  }

  Future<void> _exportAccount() async {
    final data = await _client!.rpc('export_my_data');
    if (!mounted) return;
    final json = const JsonEncoder.withIndent('  ').convert(data);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your online data'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(child: SelectableText(json)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (context.mounted) Navigator.pop(context);
              _message = 'Personal data copied. Paste it somewhere private.';
            },
            child: const Text('Copy JSON'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveName() async {
    final name = _name.text.trim();
    if (name.isEmpty || name.runes.length > 40) {
      _error = 'Enter a name of 1 to 40 characters.';
      return;
    }
    await _client!.rpc('set_profile', params: {'display_name': name});
    _editing = false;
    await _refresh();
  }

  Future<void> _invite() async {
    _invitation = await _client!.rpc<String>('create_invite');
  }

  Future<void> _scan() async {
    final owner = _client!.auth.currentUser?.id;
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScanPartnerCode()),
    );
    if (!mounted || code == null || owner != _client!.auth.currentUser?.id) {
      return;
    }
    _code.text = code;
    await _join();
  }

  Future<void> _join() async {
    final code = invitationFrom(_code.text);
    if (code == null) {
      setState(
        () => _error = 'Enter a 16-character code or trusted invitation link.',
      );
      return;
    }
    final owner = _client!.auth.currentUser?.id;
    const missing = 'Code unavailable or expired. Wait and try again.';
    String? name;
    await _run(() async {
      final preview = await _client!.rpc<Map<String, dynamic>>(
        'preview_invite',
        params: {'code': code},
      );
      name = preview['name'] as String?;
      if (name == null) _error = missing;
    });
    if (!mounted || name == null || owner != _client!.auth.currentUser?.id) {
      return;
    }
    if (!await _confirm(
      'Connect with \u2068$name\u2069?',
      'Confirm the name with your partner separately. You’ll share your online names and any content you add to this space. Daily answers appear only after both of you reply.',
      'Connect',
    )) {
      return;
    }
    await _run(() async {
      final joined = await _client!.rpc<bool>(
        'join_couple',
        params: {'code': code},
      );
      if (!joined) {
        _error = missing;
        return;
      }
      await _refresh();
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    if (mounted && _client!.auth.currentUser != null) await _run(_refresh);
  }

  Future<bool> _confirm(
    String title,
    String body,
    String action, {
    bool allowGuest = false,
  }) async {
    final owner = _client!.auth.currentUser?.id;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
    return mounted &&
        confirmed &&
        (allowGuest || owner != null) &&
        owner == _client!.auth.currentUser?.id;
  }

  Future<void> _disconnect(bool block) async {
    final status = _status!;
    final action = block ? 'Block' : 'Disconnect';
    if (!await _confirm(
      '$action ${status['partner']}?',
      'You’ll permanently lose your shared online answers, notes, games, plans and photos together. Offline data on this device stays here.${block ? ' You won’t be able to pair these two accounts again.' : ''}',
      action,
    )) {
      return;
    }
    await _run(() async {
      await _client!.rpc(
        block ? 'block_partner' : 'disconnect_partner',
        params: {'expected_couple': status['couple_id']},
      );
      _status = null;
      await _refresh();
    });
  }

  Future<void> _submit() async {
    final status = _status!;
    final answer = _answer.text.trim();
    if (answer.isEmpty || answer.runes.length > 1500) {
      _error = 'Write an answer of 1 to 1,500 characters.';
      return;
    }
    await _client!.rpc(
      'submit_answer',
      params: {
        'question_id': status['question_id'],
        'answer': answer,
        'expected_couple': status['couple_id'],
        'expected_day': status['day'],
      },
    );
    if (!mounted) return;
    _answer.clear();
    _status = null;
    await _refresh();
  }

  Widget _title(String text) => Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
  );

  Widget _box(IconData icon, String title, String body) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Icon(icon, color: colors.onPrimaryContainer, size: 32),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: colors.onPrimaryContainer,
            ),
          ),
          Text(body, style: TextStyle(color: colors.onPrimaryContainer)),
        ],
      ),
    );
  }

  Widget _action(String label, Future<void> Function() work) => FilledButton(
    onPressed: _busy ? null : () => _run(work),
    child: Text(label),
  );

  List<Widget> _authForm() {
    final registering = _page == _Page.register;
    final reset = _page == _Page.reset;
    final login = _page == _Page.login || _page == _Page.confirm;
    return [
      _box(
        Icons.favorite_outline,
        context.tr('Stay close on two phones'),
        context.tr(
          'Pair with your partner to answer at your own pace. Your offline memories, answers and XP stay on this device.',
        ),
      ),
      if (_pendingInvite != null)
        Text(
          context.tr(
            'Invitation received. Sign in to review your partner’s name before you connect.',
          ),
        ),
      if (_page == _Page.login && oauthRedirect() != null) ...[
        if (googleOAuth)
          OutlinedButton(
            onPressed: () => _run(() => _oauth(OAuthProvider.google)),
            child: Text(context.tr('Continue with Google')),
          ),
        if (appleOAuth)
          OutlinedButton.icon(
            onPressed: () => _run(() => _oauth(OAuthProvider.apple)),
            icon: const Icon(Icons.apple),
            label: Text(context.tr('Continue with Apple')),
          ),
      ],
      if (_page == _Page.confirm)
        Text(
          context.tr(
            'Check your inbox for a confirmation link. Open it, then come back here to sign in.',
          ),
        ),
      if (reset)
        Text(
          context.tr(
            'If an account exists, copy the recovery link from your email without opening it. Paste it here or enter your recovery code.',
          ),
        ),
      TextField(
        controller: _email,
        readOnly: reset || _page == _Page.confirm,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        autocorrect: false,
        decoration: InputDecoration(labelText: context.tr('Email address')),
      ),
      if (reset)
        TextField(
          controller: _token,
          keyboardType: TextInputType.text,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.oneTimeCode],
          decoration: InputDecoration(labelText: context.tr('Recovery code')),
        ),
      if (_page != _Page.requestReset)
        TextField(
          controller: _password,
          obscureText: !_showPassword,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: [
            login ? AutofillHints.password : AutofillHints.newPassword,
          ],
          decoration: InputDecoration(
            labelText: reset
                ? context.tr('New password')
                : context.tr('Password'),
            helperText: login ? null : context.tr('At least 10 characters'),
            suffixIcon: IconButton(
              tooltip: _showPassword
                  ? context.tr('Hide password')
                  : context.tr('Show password'),
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword ? Icons.visibility_off : Icons.visibility,
              ),
            ),
          ),
        ),
      _action(switch (_page) {
        _Page.register => context.tr('I’m 18+ · Create account'),
        _Page.requestReset => context.tr('Send recovery code'),
        _Page.reset => context.tr('Change password'),
        _ => context.tr('Sign in'),
      }, _authenticate),
      if (_page == _Page.confirm)
        TextButton(
          onPressed: () => _run(() async {
            await _client!.auth.resend(
              type: OtpType.signup,
              email: _email.text.trim(),
            );
            _message = 'Check your inbox for the new link.';
          }),
          child: Text(context.tr('Resend confirmation')),
        ),
      if (login)
        TextButton(
          onPressed: () => _go(_Page.requestReset),
          child: Text(context.tr('Forgot your password?')),
        ),
      OutlinedButton(
        onPressed: () =>
            _go(_page == _Page.login ? _Page.register : _Page.login),
        child: Text(
          _page == _Page.login
              ? context.tr('Create an account')
              : context.tr('Back to sign in'),
        ),
      ),
      if (registering)
        Text(
          context.tr(
            'Online accounts store your email, chosen name, pairing and online answers in Supabase. Only register on a device you trust.',
          ),
        ),
      Text(
        context.tr(
          'Sign out before sharing this device. Your session ends when this app closes completely.',
        ),
      ),
    ];
  }

  List<Widget> _pairing() {
    final invitation = _invitation;
    return [
      _box(
        Icons.link_rounded,
        'Invite your partner',
        'Anyone with your code can preview your display name. Only give it to your partner. The first person who redeems it joins your space.',
      ),
      if (invitation == null)
        _action('Create a single-use code', _invite)
      else
        InvitationCard(code: invitation),
      TextButton(
        onPressed: () => _run(() async {
          await _client!.rpc('cancel_invite');
          _invitation = null;
          _message = 'Invitations cancelled.';
        }),
        child: const Text('Cancel outstanding invitations'),
      ),
      const Divider(),
      _title('Have a code?'),
      TextField(
        controller: _code,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(labelText: 'Partner’s code or link'),
      ),
      OutlinedButton(onPressed: _join, child: const Text('Join your partner')),
      if (canScan)
        OutlinedButton.icon(
          onPressed: _scan,
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Scan a QR code'),
        ),
    ];
  }

  List<Widget> _paired(Map<String, dynamic> status) {
    final both =
        status['answered'] == true && status['partner_answered'] == true;
    return [
      _box(
        Icons.favorite_rounded,
        '${status['display_name']} & ${status['partner']}',
        '${status['xp']} shared XP  •  Online daily question',
      ),
      FilledButton.icon(
        onPressed: () => _open(
          DistanceScreen(client: _client!, expectedCouple: status['couple_id']),
        ),
        icon: const Icon(Icons.sports_esports_rounded),
        label: const Text('Play & stay close'),
      ),
      _title(questions[status['question_id'] as int].text),
      if (both) ...[
        _box(Icons.person_outline_rounded, 'You', status['answer'] as String),
        _box(
          Icons.person_outline_rounded,
          status['partner'] as String,
          status['partner_answer'] as String,
        ),
      ] else if (status['answered'] == true)
        const Text(
          'Answer sealed. Both answers will appear here when your partner responds.',
        )
      else ...[
        if (status['partner_answered'] == true)
          const Text('Your partner has answered. It’s your turn!'),
        TextField(
          controller: _answer,
          minLines: 3,
          maxLines: 6,
          maxLength: 1500,
          decoration: const InputDecoration(labelText: 'Your answer'),
        ),
        const Text(
          'You can answer once. Your partner can read it only after you’ve both replied.',
        ),
        _action('Seal my answer', _submit),
      ],
      const Text(
        'A new question arrives at midnight UTC. Pull down to refresh.',
      ),
      const Divider(),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: () => _disconnect(false),
            child: const Text('Disconnect'),
          ),
          TextButton(
            onPressed: () => _disconnect(true),
            child: const Text('Block partner'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _online() {
    final status = _status;
    return [
      if (status == null) ...[
        if (!_busy) _action('Refresh connection', _refresh),
      ] else if (status['display_name'] == null || _editing) ...[
        _title('Your online name'),
        const Text('This is what your partner will see.'),
        TextField(
          controller: _name,
          maxLength: 40,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        _action('Save name', _saveName),
      ] else ...[
        if (status['couple_id'] == null) ..._pairing() else ..._paired(status),
        OutlinedButton(
          onPressed: () => setState(() => _editing = true),
          child: Text('Edit name · ${status['display_name']}'),
        ),
      ],
      OutlinedButton.icon(
        onPressed: () => _open(CommunityScreen(client: _client!)),
        icon: const Icon(Icons.event_available),
        label: const Text('Events, content & support'),
      ),
      OutlinedButton.icon(
        onPressed: () => _open(CloudCupid(client: _client!)),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Cloud Cupid'),
      ),
      OutlinedButton.icon(
        onPressed: () => _open(PartnerAlerts(client: _client!)),
        icon: const Icon(Icons.notifications_none_rounded),
        label: const Text('Partner notifications'),
      ),
      OutlinedButton.icon(
        onPressed: () => _open(BillingScreen(client: _client!)),
        icon: const Icon(Icons.workspace_premium),
        label: const Text('HugShuffle Plus & packs'),
      ),
      TextButton(
        onPressed: () => _run(_logout),
        child: Text('Sign out · ${_client!.auth.currentUser?.email ?? ''}'),
      ),
      ExpansionTile(
        title: const Text('Online account & privacy'),
        children: [
          const Text(
            'Your export includes personal answers. Only copy it on a trusted device.',
          ),
          TextButton(
            onPressed: () => _run(_exportAccount),
            child: const Text('View and export my data'),
          ),
          TextButton(
            onPressed: _deleteAccount,
            child: Text(
              'Delete online account',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final online = _client?.auth.currentUser != null;
    final canGoBack = Navigator.of(context).canPop();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Play apart')),
        leading: canGoBack
            ? null
            : IconButton(
                tooltip: 'Home',
                icon: const Icon(Icons.home_rounded),
                onPressed: () => context.go('/'),
              ),
        actions: [
          if (online)
            IconButton(
              tooltip: 'Refresh',
              onPressed: _busy ? null : () => _run(_refresh),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: RefreshIndicator(
              onRefresh: () async {
                if (online) await _run(_refresh);
              },
              child: AbsorbPointer(
                absorbing: _busy,
                child: ListView(
                  padding: const EdgeInsets.all(22),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (!online && !widget.authFirst) ...[
                      _box(
                        Icons.mark_email_unread_outlined,
                        'Two phones, no accounts',
                        'Answer a secret question together using your private chat. Only reveal after both of you answer.',
                      ),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PlayByChat()),
                        ),
                        icon: const Icon(Icons.forum_rounded),
                        label: const Text('Play by chat'),
                      ),
                    ],
                    if (!_available) ...[
                      _box(
                        Icons.phone_iphone_rounded,
                        'One phone, two players',
                        'Play all the games together by passing one phone between you. Paired accounts and automatic online updates are unavailable in this build.',
                      ),
                      FilledButton(
                        onPressed: () => canGoBack
                            ? Navigator.of(context).pop()
                            : context.go('/'),
                        child: const Text('Back to one-phone play'),
                      ),
                    ] else ...[
                      if (_error != null)
                        Text(
                          context.tr(_error!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      if (_message != null) Text(context.tr(_message!)),
                      if (_client == null) ...[
                        if (!_busy) _action('Retry', _start),
                      ] else if (online)
                        ..._online()
                      else
                        ..._authForm(),
                    ],
                  ].expand((widget) => [widget, const SizedBox(height: 14)]).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
