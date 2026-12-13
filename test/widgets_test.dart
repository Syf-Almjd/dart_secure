import 'package:dart_secure/dart_secure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ServerDownPage shows the outage message without a back button', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ServerDownPage()));

    expect(find.text('App Server is Down'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets(
    'tempLockUser shows a countdown and then replaces itself with the target page',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => ElevatedButton(
                  onPressed:
                      () => tempLockUser(
                        context,
                        time: 2,
                        lockedPageMessage: 'Locked for now',
                        afterCountNavigateTo: const Text('Unlocked'),
                      ),
                  child: const Text('Trigger lock'),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger lock'));
      await tester.pumpAndSettle();

      expect(find.text('Locked for now'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Trigger lock'), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Unlocked'), findsOneWidget);
      expect(find.text('Locked for now'), findsNothing);
    },
  );
}
