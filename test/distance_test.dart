import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:hugshuffle/distance.dart';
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
    'remote play submits a server-bound choice and confirms each postcard',
    (tester) async {
      tester.view.physicalSize = const Size(410, 1250);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = <String, dynamic>{
        'seat': 1,
        'partner': 'Ivy',
        'xp': 40,
        'pocket': null,
        'history': [],
        'mail': [],
        'game': <String, dynamic>{
          'mode': 1,
          'kind': 1,
          'q': 'Choose a snack',
          'opts': ['Cake', 'Chips'],
          'score': 0,
          'played': false,
          'total': 3,
          'turn': 0,
          'leader': 1,
          'id': 'game-id',
          'results': [],
        },
      };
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
            case 'distance_state':
              return respond(state);
            case 'change_pocket_date':
              if (params['operation'] == 'invite') {
                state['pocket'] = {
                  'id': 'room-1',
                  'activity': params['activity'],
                  'step': -1,
                  'host': true,
                  'ready': false,
                };
              } else if (params['operation'] == 'leave') {
                state['pocket'] = null;
              } else {
                throw StateError('Unexpected date action');
              }
              return http.Response('', 204, request: request);
            case 'play_turn':
              state['game']['played'] = true;
              return http.Response('', 204, request: request);
            case 'send_postcard':
              state['mail'] = [
                {
                  'kind': params['kind'],
                  'id': 'postcard',
                  'mine': true,
                  'delivery': '2026-02-04T10:20:00Z',
                  'meeting': null,
                  'pending': false,
                  'photo': false,
                  'body': params['body'],
                },
              ];
              return respond('postcard');
            default:
              return http.Response('', 404, request: request);
          }
        }),
      );
      await client.auth.signInWithPassword(
        email: 'a@example.invalid',
        password: 'testing',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DistanceScreen(client: client, expectedCouple: 'pair-id'),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String s) async {
        final f = find.text(s);
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      expect(calls['distance_state'], {'expected_couple': 'pair-id'});
      await tap('Cake');
      expect(calls.containsKey('play_turn'), false);
      await tap('Submit turn');
      expect(calls['play_turn'], {
        'session_id': 'game-id',
        'turn_no': 0,
        'answer': 'Cake',
        'hint': null,
        'expected_couple': 'pair-id',
      });
      expect(find.text('Waiting for Ivy'), findsOneWidget);
      expect(find.text('Cake'), findsNothing);
      await tap('Pocket dates');
      await tap('Good news club');
      expect(calls.containsKey('change_pocket_date'), false);
      await tap('Invite partner');
      expect(calls['change_pocket_date']['operation'], 'invite');
      expect(calls['change_pocket_date']['expected_couple'], 'pair-id');
      expect(calls['change_pocket_date']['activity'], inInclusiveRange(0, 7));
      expect(find.text('Invitation sent'), findsOneWidget);
      await tap('Cancel invitation');
      expect(calls['change_pocket_date'], {
        'expected_couple': 'pair-id',
        'operation': 'leave',
        'room_id': 'room-1',
        'expected_step': -1,
      });
      await tap('Postcards');
      await tap('Write a postcard');
      await tester.enterText(find.byType(TextField), 'A warm hello');
      await tap('Review & send');
      expect(calls.containsKey('send_postcard'), false);
      await tap('Send');
      expect(calls['send_postcard']['expected_couple'], 'pair-id');
      expect(calls['send_postcard']['body'], 'A warm hello');
      expect(find.text('A warm hello'), findsOneWidget);
      await tap('Plans');
      await tap('Plan time together');
      await tester.enterText(find.byType(TextField), 'Let’s call!');
      await tap('Review & send');
      expect(
        find.text('Choose a time after delivery for this plan.'),
        findsOneWidget,
      );
      expect(calls['send_postcard']['body'], 'A warm hello');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() => client.dispose());
    },
  );
}
