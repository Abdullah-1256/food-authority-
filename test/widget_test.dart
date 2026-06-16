import 'package:flutter_test/flutter_test.dart';

import 'package:sci_insites/main.dart';

void main() {
  testWidgets('App loads correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SciInsitesApp());

    // Verify that the MaterialApp loads
    expect(find.byType(SciInsitesApp), findsOneWidget);
  });
}
