// Basic smoke test — verifies the app widget can be instantiated.
//
// This will be expanded with proper widget and unit tests as features
// are migrated to the Cubit/Repository architecture.

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_app/app.dart';

void main() {
  testWidgets('SanadApp smoke test — widget renders', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SanadApp());

    // Verify the app renders without crashing.
    expect(find.byType(SanadApp), findsOneWidget);
  });
}
