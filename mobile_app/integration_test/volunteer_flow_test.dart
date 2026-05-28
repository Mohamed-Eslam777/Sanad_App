// integration_test/volunteer_flow_test.dart
//
// E2E Integration Test — Volunteer Dashboard Search & Filter Flow
// Feature #122
//
// Run on a connected device or emulator:
//   flutter test integration_test/volunteer_flow_test.dart
//
// Run with a specific device:
//   flutter test integration_test/volunteer_flow_test.dart -d <device-id>
//
// NOTE: This test starts the full app (main.dart). It assumes the user is
// already authenticated (token persisted in SharedPreferences) OR that the app
// routes directly to the Volunteer Dashboard when a valid session exists.
// For CI pipelines without a running backend, stub the auth state beforehand
// or point API_BASE_URL at a local mock server via the --dart-define flag:
//   flutter test integration_test/volunteer_flow_test.dart \
//     --dart-define=API_BASE_URL=http://localhost:8000

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:mobile_app/main.dart' as app;

void main() {
  // Initialise the integration test binding before any test runs.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Volunteer Dashboard — Search and Filter E2E Flow', () {
    // -----------------------------------------------------------------------
    // Happy-path: search TextField exists and accepts input
    // -----------------------------------------------------------------------
    testWidgets(
      'Volunteer Dashboard Search and Filter E2E Flow',
      (tester) async {
        // ── Boot the full app ──────────────────────────────────────────────
        app.main();

        // Allow the splash / login screen and any initial navigation to settle.
        // pumpAndSettle waits until there are no more pending frames.
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // ── Navigate to Volunteer Dashboard ────────────────────────────────
        // If the app starts on a login screen, skip straight to the dashboard
        // by tapping the login button (assumes credentials from env).
        //
        // Credentials are injected via --dart-define in CI:
        //   --dart-define=E2E_EMAIL=volunteer@test.com
        //   --dart-define=E2E_PASSWORD=Test1234!
        const testEmail = String.fromEnvironment(
          'E2E_EMAIL',
          defaultValue: 'volunteer@test.com',
        );
        const testPassword = String.fromEnvironment(
          'E2E_PASSWORD',
          defaultValue: 'Test1234!',
        );

        // If we land on a login screen, fill and submit the form.
        final emailFieldFinder = find.byKey(const ValueKey('login_email_field'));
        if (tester.any(emailFieldFinder)) {
          await tester.enterText(emailFieldFinder, testEmail);
          await tester.enterText(
            find.byKey(const ValueKey('login_password_field')),
            testPassword,
          );
          await tester.tap(find.byKey(const ValueKey('login_submit_button')));
          await tester.pumpAndSettle(const Duration(seconds: 5));
        }

        // ── Verify the Search TextField is present ─────────────────────────
        // The Volunteer Dashboard renders a search TextField only when the
        // cubit emits VolunteerDashboardLoaded. We wait up to 10 seconds for
        // data to load (network-dependent in a real E2E run).
        final searchField = find.byType(TextField).first;
        await tester.pumpAndSettle(const Duration(seconds: 10));
        expect(searchField, findsOneWidget,
            reason: 'Search TextField must be visible on the Volunteer Dashboard');

        // ── Enter a search query ───────────────────────────────────────────
        await tester.enterText(searchField, 'test query');
        await tester.pumpAndSettle();

        // The TextField must contain the entered text.
        expect(
          find.widgetWithText(TextField, 'test query'),
          findsOneWidget,
          reason: 'Search field must reflect entered text',
        );

        // ── Tap the MEDICAL ChoiceChip ─────────────────────────────────────
        // The chip row is built from the request types returned by the backend.
        // Scroll horizontally if needed to find the chip.
        final medicalChip = find.widgetWithText(ChoiceChip, 'MEDICAL');
        if (tester.any(medicalChip)) {
          await tester.tap(medicalChip);
          await tester.pumpAndSettle();

          // After tapping, the MEDICAL chip must be selected (visual check).
          final selectedChip = tester.widget<ChoiceChip>(medicalChip);
          expect(
            selectedChip.selected,
            isTrue,
            reason: 'MEDICAL chip should be selected after tap',
          );
        }

        // ── Clear the search field ─────────────────────────────────────────
        await tester.enterText(searchField, '');
        await tester.pumpAndSettle();

        // The screen must still be alive with no fatal errors — verifies that
        // clearing search does not crash the widget tree.
        expect(find.byType(Scaffold), findsWidgets,
            reason: 'App must not crash after clearing search text');
      },
    );
  });
}
