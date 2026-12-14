import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hugshuffle/billing.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';

class _LocalJson extends YAJsonIsolate {
  @override
  Future<void> initialize() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<dynamic> decode(String json) async => jsonDecode(json);
  @override
  Future<String> encode(Object? json) async => jsonEncode(json);
}

void main() {
  test('products must match sku, currency, price, category and period', () {
    expect(shopItems.map((p) => p.id).toSet(), hasLength(9));
    expect(shopItems.where((p) => !p.subscription), hasLength(7));
    final monthly = shopItems.first;
    const plan = ProductCategory.subscription;
    const pack = ProductCategory.nonSubscription;
    StoreProduct product(
      String id,
      ProductCategory kind, {
      String? period,
      String currency = 'EUR',
      double amount = 5,
    }) => StoreProduct(
      id,
      'description',
      'title',
      amount,
      '€5',
      currency,
      productCategory: kind,
      subscriptionPeriod: period,
    );
    expect(monthly.matches(product(monthly.id, plan, period: 'P1M')), isTrue);
    expect(
      monthly.matches(product('${monthly.id}:base-plan', plan, period: 'P1M')),
      isTrue,
    );
    expect(
      monthly.matches(product(monthly.id, plan, period: 'P1M', amount: 0)),
      isFalse,
    );
    expect(
      monthly.matches(product(monthly.id, plan, period: 'P1M', currency: '')),
      isFalse,
    );
    expect(monthly.matches(product(monthly.id, pack)), isFalse);
    expect(monthly.matches(product(monthly.id, plan, period: 'P1Y')), isFalse);
    expect(monthly.matches(product('unknown', plan, period: 'P1M')), isFalse);
    for (final item in shopItems.skip(2)) {
      expect(item.matches(product(item.id, pack)), isTrue);
      expect(item.matches(product(item.id, plan, period: 'P1Y')), isFalse);
      expect(item.sample, isNotEmpty);
    }
  });
  testWidgets('guest catalog has free preview play and no checkout', (t) async {
    t.view.physicalSize = const Size(360, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: BillingScreen()));
    await t.pumpAndSettle();
    expect(find.text('HugShuffle Plus'), findsOneWidget);
    expect(find.textContaining('Catalog preview'), findsOneWidget);
    expect(find.text('Restore purchases'), findsNothing);
    expect(find.text('Review subscription'), findsNothing);
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('sample-romantic_nights')),
      240,
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey("sample-romantic_nights")));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sample-romantic_nights')));
    await t.pumpAndSettle();
    expect(find.text('Sample card'), findsOneWidget);
    await t.tap(find.text('Done together'));
    await t.pumpAndSettle();
    expect(find.text('Sample complete'), findsOneWidget);
    expect(find.text('1 of 1 completed'), findsOneWidget);
    await t.tap(find.text('Back to packs'));
    await t.pumpAndSettle();
    expect(find.text('Review purchase'), findsNothing);
    expect(find.text('Download'), findsNothing);
  });
  testWidgets(
    'server rechecks a purchased pack and revocation on every opening',
    (t) async {
      var calls = 0;
      final client = SupabaseClient(
        'https://example.invalid',
        'demo-key',
        isolate: _LocalJson(),
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          http.Response reply(Object value, {int status = 200}) =>
              http.Response(
                jsonEncode(value),
                status,
                headers: {'content-type': 'application/json'},
                request: request,
              );
          switch (request.url.pathSegments.last) {
            case 'token':
              final encoded = base64Url.encode(
                utf8.encode('{"sub":"123","exp":4070908800}'),
              );
              return reply({
                'access_token': 'e30.$encoded.signature',
                'token_type': 'bearer',
                'refresh_token': 'sample',
                'expires_in': 3600,
                'user': {
                  'id': '123',
                  'aud': 'authenticated',
                  'created_at': '2026-01-01T00:00:00Z',
                },
              });
            case 'billing_status':
              return reply({
                'customer': 'test-customer',
                'premium': false,
                'packs': ['romantic_nights'],
              });
            case 'pack_cards':
              expect(jsonDecode(request.body), {'pack': 'romantic_nights'});
              calls++;
              if (calls > 1) {
                return reply({
                  'message': 'Pack access unavailable',
                  'code': 'P0001',
                }, status: 403);
              }
              return reply([
                ['An evening together', 'Tell me a story.'],
              ]);
            default:
              throw StateError('Unexpected API');
          }
        }),
      );
      await client.auth.signInWithPassword(
        email: 'test@example.invalid',
        password: 'sample-password',
      );
      await t.pumpWidget(MaterialApp(home: BillingScreen(client: client)));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Play pack'), 220);
      expect(find.text('Download'), findsOneWidget);
      await t.tap(find.text('Play pack'));
      await t.pumpAndSettle();
      expect(find.text('Tell me a story.'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Play pack'));
      await t.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Play pack'), findsNothing);
      expect(find.text('Tell me a story.'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(() => client.dispose());
    },
  );
}
