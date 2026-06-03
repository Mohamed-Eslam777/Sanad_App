// Basic smoke test — verifies the app widget can be instantiated.
//
// This will be expanded with proper widget and unit tests as features
// are migrated to the Cubit/Repository architecture.

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_app/app.dart';

void main() {
  setUpAll(() async {
    // Mock flutter_secure_storage so its native channel does not throw
    // MissingPluginException when SanadApp boots the locator.
    FlutterSecureStorage.setMockInitialValues({});

    // Prevent dotenv NotInitializedError during app startup in tests.
    dotenv.testLoad(fileInput: '');
  });

  testWidgets('SanadApp smoke test — widget renders', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SanadApp());

    // Verify the app renders without crashing.
    expect(find.byType(SanadApp), findsOneWidget);
  });
}
