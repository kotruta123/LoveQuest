import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hugshuffle/catalog.dart';
import 'package:hugshuffle/connect.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';

// Widget tests use a simulated clock. Keep JSON work in that same zone.
class _Json extends YAJsonIsolate {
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
  testWidgets(
    'offline build explains setup without collecting credentials',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ConnectScreen(name: 'Sky')),
      );
      expect(find.text('One phone, two players'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    skip: const String.fromEnvironment('SUPABASE_URL') != '',
  );

  testWidgets('pair, reveal, disconnect, export and delete account', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(450, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final status = <String, dynamic>{
      'display_name': 'Taylor',
      'couple_id': null,
      'partner': null,
      'question_id': 12,
      'day': '2026-04-20',
      'answered': false,
      'partner_answered': false,
      'answer': null,
      'partner_answer': null,
      'xp': 0,
    };
    const code = 'F0F0F0F0F0F0F0F0';
    final calls = <String, dynamic>{};
    final client = SupabaseClient(
      'https://app.example.invalid',
      'demo-public',
      isolate: _Json(),
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        http.Response respond(Object? value) => http.Response(
          jsonEncode(value),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
        if (request.url.path == '/auth/v1/token') {
          final claims = base64Url.encode(
            utf8.encode('{"sub":"123","exp":4070908800}'),
          );
          return respond({
            'access_token': 'e30.$claims.signature',
            'token_type': 'bearer',
            'expires_in': 3600,
            'refresh_token': 'test',
            'user': {
              'id': '123',
              'aud': 'authenticated',
              'created_at': '2026-01-01T00:00:00.000Z',
            },
          });
        }
        final action = request.url.pathSegments.last;
        final params = request.body.isEmpty ? {} : jsonDecode(request.body);
        calls[action] = params;
        switch (action) {
          case 'couple_status':
            return respond(status);
          case 'preview_invite':
            return respond(params['code'] == code ? {'name': 'Sky'} : {});
          case 'join_couple':
            if (params['code'] != code) return respond(false);
            status['partner'] = 'Sky';
            status['couple_id'] = 'pair';
            return respond(true);
          case 'submit_answer':
            status['answered'] = true;
            status['answer'] = params['answer'];
            return http.Response('', 204, request: request);
          case 'export_my_data':
            return respond({'display_name': 'Taylor', 'pairing': null});
          case 'delete_my_account':
          case 'logout':
            return http.Response('', 204, request: request);
          case 'disconnect_partner':
            status['couple_id'] = null;
            status['partner'] = null;
            return http.Response('', 204, request: request);
          default:
            return http.Response('', 404);
        }
      }),
    );
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ConnectScreen.testing(name: 'Taylor', client: client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'a@example.invalid');
    await tester.enterText(find.byType(TextField).last, 'local-test-only');
    await tap('Sign in');
    expect(
      find.text('Join your partner'),
      findsOneWidget,
      reason:
          '$calls | ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data)}',
    );
    await tester.enterText(find.byType(TextField), 'f0f0-f0f0-f0f0-f0f0');
    await tap('Join your partner');
    expect(find.textContaining('Sky'), findsOneWidget);
    expect(calls['join_couple'], isNull);
    await tap('Cancel');
    expect(calls['join_couple'], isNull);
    await tap('Join your partner');
    await tap('Connect');
    expect(calls['join_couple'], {'code': code});
    expect(find.text(questions[12].text), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'A walk');
    await tap('Seal my answer');
    expect(calls['submit_answer'], {
      'expected_couple': 'pair',
      'expected_day': '2026-04-20',
      'question_id': 12,
      'answer': 'A walk',
    });
    expect(find.textContaining('Answer sealed.'), findsOneWidget);
    expect(find.text('A walk'), findsNothing);
    status['partner_answered'] = true;
    status['partner_answer'] = 'Coffee';
    status['xp'] = 10;
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('A walk'), findsOneWidget);
    expect(find.text('Coffee'), findsOneWidget);
    await tap('Disconnect');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Disconnect'),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls['disconnect_partner'], {'expected_couple': 'pair'});
    expect(find.text('Coffee'), findsNothing);
    expect(find.text('Join your partner'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Online account & privacy'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tap('Online account & privacy');
    // The app keeps its progress indicator active until this modal closes.
    final export = find.text('View and export my data');
    await tester.ensureVisible(export);
    await tester.tap(export);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Your online data'), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      contains('Taylor'),
    );
    expect(calls.containsKey('export_my_data'), isTrue);
    await tap('Close');
    await tap('Delete online account');
    await tap('Cancel');
    expect(calls.containsKey('delete_my_account'), isFalse);
    expect(client.auth.currentUser, isNotNull);
    await tap('Delete online account');
    await tap('Delete permanently');
    expect(calls.containsKey('delete_my_account'), isTrue);
    expect(client.auth.currentUser, isNull);
    expect(find.text('Sign in'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => client.dispose());
  });
}
