// Basic Flutter widget test for everydo app.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:everydo/app.dart';

void main() {
  testWidgets('App loads and displays home screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: EveryDoApp(),
      ),
    );

    // Verify that the app title is displayed.
    expect(find.text('everydo'), findsOneWidget);

    // Verify that the foundation placeholder text is displayed.
    expect(find.text('Foundation ready - Task UI coming next'), findsOneWidget);
  });
}
