import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'ui.dart';

/// USD figures are for unconfigured previews only. Never send these to billing.
class ShopItem {
  const ShopItem(
    this.id,
    this.name,
    this.usd,
    this.icon,
    this.sample, {
    this.period,
  });
  final String id, name, usd, sample;
  final IconData icon;
  final String? period;
  bool get subscription => period != null;

  bool matches(StoreProduct p) {
    if (id != p.identifier.split(':').first ||
        p.priceString.trim().isEmpty ||
        p.currencyCode.isEmpty ||
        !p.price.isFinite ||
        p.price <= 0) {
      return false;
    }
    if (!subscription) {
      return p.productCategory == ProductCategory.nonSubscription &&
          p.identifier == id &&
          p.subscriptionPeriod == null;
    }
    return p.productCategory == ProductCategory.subscription &&
        p.subscriptionPeriod == (period == 'month' ? 'P1M' : 'P1Y') &&
        p.defaultOption?.isPrepaid != true &&
        p.defaultOption?.installmentsInfo == null;
  }
}

const shopItems = [
  ShopItem(
    'plus_monthly',
    'Monthly',
    r'$5.99',
    Icons.favorite_rounded,
    '',
    period: 'month',
  ),
  ShopItem(
    'plus_annual',
    'Annual',
    r'$39.99',
    Icons.calendar_month_rounded,
    '',
    period: 'year',
  ),
  ShopItem(
    'romantic_nights',
    'Romantic Nights',
    r'$2.99',
    Icons.nightlight_round,
    'Pretend tonight is your first date. Introduce yourself using only things you discovered this year.',
  ),
  ShopItem(
    'deep_conversations',
    'Deep Conversations',
    r'$3.99',
    Icons.bubble_chart_rounded,
    'What do you enjoy doing together even when neither of you speaks?',
  ),
  ShopItem(
    'long_distance',
    'Long-Distance Adventures',
    r'$3.99',
    Icons.public_rounded,
    'Choose a book within reach and read the first sentence aloud. Invent a story that connects both opening lines.',
  ),
  ShopItem(
    'funny_challenges',
    'Funny Couples Challenges',
    r'$2.99',
    Icons.sentiment_very_satisfied_rounded,
    'One of you is a chef. The other orders a three-course meal using only animal sounds.',
  ),
  ShopItem(
    'wedding_prep',
    'Wedding Preparation',
    r'$4.99',
    Icons.celebration_rounded,
    'What would you do with an extra twenty minutes together on the day?',
  ),
  ShopItem(
    'travel_adventures',
    'Travel Adventures',
    r'$3.99',
    Icons.luggage_rounded,
    'Sketch a postcard showing a city you have never visited. Swap drawings and guess the destinations.',
  ),
  ShopItem(
    'escape_rooms',
    'Mystery Escape Rooms',
    r'$4.99',
    Icons.vpn_key_rounded,
    'One of you asks the riddle, the other guesses. What has keys but opens no locks?',
  ),
];

const _iosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');
const _androidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
const _terms = String.fromEnvironment('BILLING_TERMS_URL');
const _privacy = String.fromEnvironment('BILLING_PRIVACY_URL');
const _enabled = bool.fromEnvironment('ENABLE_STORE');
bool _https(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty;
}

String get _key {
  if (kIsWeb || !_enabled || !_https(_terms) || !_https(_privacy)) return '';
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS when _iosKey.startsWith('appl_') => _iosKey,
    TargetPlatform.android when _androidKey.startsWith('goog_') => _androidKey,
    _ => '',
  };
}

class _Access {
  final String customer;
  final bool plus;
  final DateTime? ownUntil;
  final Set<String> packs;
  _Access(Map json)
    : customer = json['customer'] as String,
      plus = json['premium'] == true,
      ownUntil = DateTime.tryParse(json['own_until'] ?? '')?.toLocal(),
      packs = Set<String>.from(json['packs']);
  bool allows(String id) => plus || packs.contains(id);
}

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key, this.client});
  final SupabaseClient? client;
  @override
  State<BillingScreen> createState() => _BillingState();
}

class _BillingState extends State<BillingScreen> {
  _Access? _access;
  Map<String, StoreProduct> _products = {};
  String? _notice, _waitingFor;
  bool _busy = false;
  SupabaseClient? get client => widget.client;
  late final String? _account = client?.auth.currentUser?.id;
  bool get _signed =>
      _account != null && client?.auth.currentUser?.id == _account;
  bool get _store => _signed && _key.isNotEmpty;
  StreamSubscription<AuthState>? _session;

  @override
  void initState() {
    super.initState();
    if (_signed) {
      _session = client!.auth.onAuthStateChange.listen((event) {
        if (mounted && !_signed) {
          setState(() {
            _access = null;
            _products = {};
            _waitingFor = null;
            _notice = 'Sign in again to check purchases.';
          });
        }
      });
      _run(_refresh);
    }
  }

  @override
  void dispose() {
    _session?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() fn) async {
    if (_busy || !mounted) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await fn();
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      _notice = switch (code) {
        PurchasesErrorCode.purchaseCancelledError => 'Purchase canceled.',
        PurchasesErrorCode.paymentPendingError =>
          'Awaiting store approval. Check access later.',
        _ =>
          'The store could not confirm this request. Check your purchase history before trying again.',
      };
    } catch (_) {
      _notice = 'Could not verify access. Check your connection and refresh.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _assertAccount() {
    if (!mounted || !_signed) throw StateError('Session changed');
  }

  Future<_Access> _status() async {
    _assertAccount();
    final data = await client!.rpc<Map<String, dynamic>>('billing_status');
    _assertAccount();
    final a = _Access(data);
    if (a.customer.isEmpty) throw StateError('Missing account');
    _access = a;
    if (_waitingFor != null && a.allows(_waitingFor!)) _waitingFor = null;
    return a;
  }

  Future<void> _storeAccount(_Access access) async {
    if (!_store) throw StateError('Not configured');
    if (!await Purchases.isConfigured) {
      _assertAccount();
      await Purchases.configure(
        PurchasesConfiguration(_key)..appUserID = access.customer,
      );
    } else if (await Purchases.appUserID != access.customer) {
      _assertAccount();
      await Purchases.logIn(access.customer);
    }
    if (await Purchases.appUserID != access.customer) {
      throw StateError('Billing identity changed');
    }
    _assertAccount();
  }

  Future<void> _refresh() async {
    _access = null;
    _products = {};
    final access = await _status();
    if (!_store) return;
    await _storeAccount(access);
    final products = <StoreProduct>[];
    for (final group in ProductCategory.values) {
      final ids = shopItems
          .where(
            (item) =>
                item.subscription == (group == ProductCategory.subscription),
          )
          .map((x) => x.id)
          .toList();
      products.addAll(await Purchases.getProducts(ids, productCategory: group));
    }
    _assertAccount();
    for (final item in shopItems) {
      final matches = products.where(item.matches);
      // Ambiguous plan or period. Never pick a different SKU silently.
      if (matches.length == 1) _products[item.id] = matches.single;
    }
    if (_products.isEmpty) _notice = 'No products are available in this store.';
  }

  Future<void> _purchase(ShopItem item) async {
    final product = _products[item.id]!;
    final disclosure = item.subscription
        ? '${product.priceString} per ${item.period}. Renews automatically until canceled. You can manage renewal in your store account.'
        : '${product.priceString} once for this account. Does not renew.';
    if (!await confirm(
      context,
      item.name,
      '$disclosure Review the final terms and any trial in the store before confirming.',
      'Continue to store',
    )) {
      return;
    }
    final access = await _status();
    if (access.allows(item.id)) return;
    await _storeAccount(access);
    _waitingFor = item.id;
    try {
      await Purchases.purchase(PurchaseParams.storeProduct(product));
    } on PlatformException catch (error) {
      if (PurchasesErrorHelper.getErrorCode(error) !=
          PurchasesErrorCode.paymentPendingError) {
        _waitingFor = null;
      }
      rethrow;
    }
    // The SDK result is never a grant. Require a verified webhook.
    for (final seconds in [0, 2, 4]) {
      if (seconds > 0) await Future<void>.delayed(Duration(seconds: seconds));
      if ((await _status()).allows(item.id)) {
        _notice = 'Access confirmed.';
        return;
      }
    }
    _notice =
        'Waiting for the provider. Refresh later instead of purchasing again.';
  }

  Future<void> _restore() async {
    final access = await _status();
    await _storeAccount(access);
    await Purchases.restorePurchases();
    final next = await _status();
    _notice = next.plus || next.packs.isNotEmpty
        ? 'Checked your current access.'
        : 'No verified purchases yet. Allow time for store verification, then refresh.';
  }

  Future<List<List<String>>> _cards(ShopItem item) async {
    // Reauthorize each time, including after a breakup or refund.
    _assertAccount();
    try {
      final rows = await client!.rpc<List>(
        'pack_cards',
        params: {'pack': item.id},
      );
      _assertAccount();
      final cards = rows.map((e) => List<String>.from(e)).toList()..shuffle();
      if (cards.isEmpty ||
          cards.any((row) => row.length != 2 && row.length != 4)) {
        throw StateError('Invalid pack');
      }
      return cards;
    } catch (_) {
      _access = null;
      _products = {};
      rethrow;
    }
  }

  Future<void> _play(ShopItem item) async {
    final cards = await _cards(item);
    if (mounted) await open(context, _Deck(name: item.name, cards: cards));
  }

  Future<void> _download(ShopItem item) async {
    if (!await confirm(
      context,
      'Download ${item.name}?',
      'Save a plain text copy with all prompts, hints and answers for personal use. The file will remain available outside the app.',
      'Continue',
    )) {
      return;
    }
    // Only a one-time purchase allows a permanent copy.
    if (!(await _status()).packs.contains(item.id)) {
      _notice = 'Your purchase could not be confirmed.';
      return;
    }
    final cards = await _cards(item);
    if (!mounted) return;
    final body = [
      'HugShuffle • ${item.name}',
      for (final c in cards) ...['', c.first, c[1]],
      if (cards.any((c) => c.length == 4)) ...[
        '',
        'Hints and answers',
        for (final c in cards)
          if (c.length == 4) ...['', c.first, c[2], c[3]],
      ],
    ].join('\n');
    final box = context.findRenderObject() as RenderBox;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(utf8.encode(body), mimeType: 'text/plain')],
          fileNameOverrides: ['HugShuffle-${item.id}.txt'],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      _notice = 'Could not save this pack. Try again on another device.';
    }
  }

  Future<void> _link(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this link.')),
      );
    }
  }

  Widget _offer(ShopItem item) {
    final product = _products[item.id];
    final access = _access;
    final included = access?.allows(item.id) == true;
    final price =
        product?.priceString ??
        (_store ? 'Unavailable now' : 'USD ${item.usd} · Preview');
    final title = item.subscription ? 'Plus · ${item.name}' : item.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: panel(context, [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: item.subscription ? butter : lilac,
              child: Icon(item.icon, color: ink),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: font(18))),
          ],
        ),
        const SizedBox(height: 10),
        if (!included)
          Text(
            '${item.subscription ? 'Per ${item.period}' : 'One time'} · $price',
          ),
        if (!item.subscription) ...[
          Text(
            included
                ? (access!.packs.contains(item.id)
                      ? 'Owned · 8 cards'
                      : 'Included with Plus · 8 cards')
                : '8 activities for two',
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (!item.subscription && included)
              FilledButton.icon(
                onPressed: _busy ? null : () => _run(() => _play(item)),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Play pack'),
              ),
            if (!item.subscription && access?.packs.contains(item.id) == true)
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _run(() => _download(item)),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Download'),
              ),
            if (!included && !item.subscription)
              OutlinedButton(
                key: ValueKey('sample-${item.id}'),
                onPressed: () => open(
                  context,
                  _Deck(
                    name: item.name,
                    cards: [
                      [
                        'Sample card',
                        item.sample,
                        if (item.id == 'escape_rooms') ...[
                          'Think about musical instruments.',
                          'A piano.',
                        ],
                      ],
                    ],
                  ),
                ),
                child: const Text('Try a card'),
              ),
            if (!included && product != null && _waitingFor == null)
              FilledButton(
                onPressed: _busy ? null : () => _run(() => _purchase(item)),
                child: Text(
                  item.subscription ? 'Review subscription' : 'Review purchase',
                ),
              ),
          ],
        ),
      ], pad: 18),
    );
  }

  @override
  Widget build(BuildContext context) {
    final access = _access;
    final until = access?.ownUntil;
    final plus = access?.plus == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Plus & packs')),
      body: SafeArea(
        child: page([
          panel(context, [
            Center(child: art('letter', 100)),
            Text(
              plus ? 'Your Plus library' : 'HugShuffle Plus',
              style: font(27, ink),
            ),
            const SizedBox(height: 8),
            Text(
              'One subscription includes all seven packs for you and your connected partner.',
              style: font(16, ink, FontWeight.w700),
            ),
            if (until != null)
              Text(
                'Current period ends ${MaterialLocalizations.of(context).formatMediumDate(until)}.',
                style: font(15, ink),
              ),
            if (plus && until == null)
              Text(
                'Shared by your partner while connected.',
                style: font(15, ink),
              ),
          ], color: blush),
          const SizedBox(height: 16),
          if (!_signed)
            const Text(
              'Catalog preview. Enjoy a sample from each pack for free. Purchases require an online account and a configured mobile store.',
            ),
          if (_signed && !_store)
            const Text(
              'Checkout is unavailable in this build. You can play verified purchases here.',
            ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: LinearProgressIndicator(),
            ),
          if (_notice != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(_notice!, style: font(15)),
            ),
          if (_signed)
            Wrap(
              spacing: 6,
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : () => _run(_refresh),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh access'),
                ),
                if (_store)
                  TextButton(
                    onPressed: _busy ? null : () => _run(_restore),
                    child: const Text('Restore purchases'),
                  ),
              ],
            ),
          if (!plus) ...[
            const SizedBox(height: 16),
            for (final item in shopItems.where((x) => x.subscription))
              _offer(item),
            const Text(
              'Subscriptions renew automatically until canceled. Any eligible trial and your renewal price are shown by the store before purchase.',
            ),
          ],
          const SizedBox(height: 22),
          Text('Game packs', style: font(24)),
          const SizedBox(height: 6),
          const Text(
            'Play together on a shared screen. Opening packs requires a connection. One-time purchases include a downloadable text edition for the buyer.',
          ),
          const SizedBox(height: 14),
          for (final item in shopItems.where((x) => !x.subscription))
            _offer(item),
          Text('Manage your subscription', style: font(20)),
          const SizedBox(height: 6),
          const Text(
            'Use the store that billed you. Disconnecting or deleting your profile will not cancel renewals. If you separate, Plus stays with the buyer. Your local memories remain available.',
          ),
          Wrap(
            spacing: 6,
            children: [
              TextButton(
                onPressed: () =>
                    _link('https://apps.apple.com/account/subscriptions'),
                child: const Text('Apple subscriptions'),
              ),
              TextButton(
                onPressed: () => _link(
                  'https://play.google.com/store/account/subscriptions',
                ),
                child: const Text('Google Play subscriptions'),
              ),
              if (_https(_terms))
                TextButton(
                  onPressed: () => _link(_terms),
                  child: const Text('Terms of use'),
                ),
              if (_https(_privacy))
                TextButton(
                  onPressed: () => _link(_privacy),
                  child: const Text('Privacy policy'),
                ),
            ],
          ),
        ], width: 610),
      ),
    );
  }
}

class _Deck extends StatefulWidget {
  const _Deck({required this.name, required this.cards});
  final List<List<String>> cards;
  final String name;
  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> {
  int pos = 0, completed = 0;
  bool hint = false, solution = false;
  void _next(bool done) => setState(() {
    pos++;
    if (done) completed++;
    hint = solution = false;
  });
  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    final card = pos < cards.length ? cards[pos] : null;
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: SafeArea(
        child: page([
          if (card == null) ...[
            Center(child: art('pet', 150)),
            Text(
              cards.length == 1 ? 'Sample complete' : 'End of pack',
              style: font(26),
              textAlign: TextAlign.center,
            ),
            Center(child: Text('$completed of ${cards.length} completed')),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to packs'),
            ),
          ] else ...[
            Text('Card ${pos + 1} of ${cards.length}', style: font(16)),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (pos + 1) / cards.length,
              borderRadius: BorderRadius.circular(15),
            ),
            const SizedBox(height: 20),
            panel(context, [
              Text(card[0], style: font(23, ink)),
              const SizedBox(height: 14),
              Text(card[1], style: font(19, ink, FontWeight.w700)),
              if (card.length == 4) ...[
                const SizedBox(height: 20),
                if (hint)
                  Text(card[2], style: font(16, ink))
                else
                  OutlinedButton(
                    onPressed: () => setState(() => hint = true),
                    style: OutlinedButton.styleFrom(foregroundColor: ink),
                    child: const Text('Show hint'),
                  ),
                if (solution)
                  Text(card[3], style: font(18, ink))
                else
                  TextButton(
                    onPressed: () => setState(() => solution = true),
                    style: TextButton.styleFrom(foregroundColor: ink),
                    child: const Text('Reveal answer'),
                  ),
              ],
            ], color: palette[pos % palette.length]),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => _next(true),
              child: const Text('Done together'),
            ),
            TextButton(
              onPressed: () => _next(false),
              child: const Text('Skip'),
            ),
          ],
        ], width: 560),
      ),
    );
  }
}
