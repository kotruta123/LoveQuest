import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/connect.dart';

void main() {
  testWidgets(
    'two guest phones exchange codes, reveal, and clear independently',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 754);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final active = ValueNotifier(0);
      await tester.pumpWidget(
        ValueListenableBuilder<int>(
          valueListenable: active,
          builder: (_, value, child) => IndexedStack(
            alignment: Alignment.topLeft,
            index: value,
            children: [
              for (final name in ['Rae', 'Ari'])
                ProviderScope(
                  child: MaterialApp(home: ConnectScreen(name: name)),
                ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final finder = find.text(label);
        await tester.scrollUntilVisible(
          finder,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> send(String text, String action) async {
        await tester.scrollUntilVisible(
          find.byType(TextField),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(find.byType(TextField), text);
        await tester.pumpAndSettle();
        await tap(action);
        expect(tester.takeException(), isNull);
      }

      Future<String> outgoing() async {
        await tap('Show code');
        return tester.widget<SelectableText>(find.byType(SelectableText)).data!;
      }

      Future<void> switchTo(int i) async {
        active.value = i;
        await tester.pumpAndSettle();
      }

      await tap('Play by chat');
      await send('At the lake', 'Create invitation');
      final first = await outgoing();
      await switchTo(1);
      await tap('Play by chat');
      await tap('Join a round');
      await send(first, 'See the question');
      expect(find.text('At the lake'), findsNothing);
      await send('Our first dance', 'Seal my reply');
      final second = await outgoing();
      expect(find.text('At the lake'), findsNothing);
      await switchTo(0);
      await send(second, 'Reveal both answers');
      expect(find.text('Our first dance'), findsOneWidget);
      final third = await outgoing();
      await switchTo(1);
      await send(third, 'Reveal both answers');
      expect(find.text('At the lake'), findsOneWidget);
      await tap('Clear this round');
      await tester.tap(find.text('Clear round'));
      await tester.pumpAndSettle();
      expect(find.text('At the lake'), findsNothing);
      await switchTo(0);
      expect(find.text('Our first dance'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      active.dispose();
    },
    skip: const String.fromEnvironment('SUPABASE_URL') != '',
  );
}
