import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ainki/main.dart';

void main() {
  testWidgets('App starts and shows deck list screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: AinkiApp(),
      ),
    );

    // Allow async operations to complete
    await tester.pumpAndSettle();

    // Verify that the app title is shown
    expect(find.text('Ainki'), findsOneWidget);

    // Verify import button is present
    expect(find.text('Import'), findsOneWidget);
  });
}
