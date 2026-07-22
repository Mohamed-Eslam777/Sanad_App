// integration_test/app_lifecycle_test.dart
//
// App Lifecycle Integration Tests
// Covers: Auth login, Volunteer dashboard load, Individual create-request flow.
//
// Run on a connected device or emulator:
//   flutter test integration_test/app_lifecycle_test.dart
//
// Supply credentials via --dart-define (required — no defaults):
//   flutter test integration_test/app_lifecycle_test.dart \
//     --dart-define=NEEDY_EMAIL=<needy_email> \
//     --dart-define=NEEDY_PASSWORD=<needy_password> \
//     --dart-define=VOLUNTEER_EMAIL=<volunteer_email> \
//     --dart-define=VOLUNTEER_PASSWORD=<volunteer_password>
//
// NOTE: These tests boot the full real app (main.dart) and communicate with
// the live backend. They are NOT unit/widget tests — do not add mock stubs.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:mobile_app/main.dart' as app;
import 'package:mobile_app/features/individual/ui/screens/individual_dashboard.dart';
import 'package:mobile_app/features/volunteer/ui/screens/volunteer_dashboard.dart';

// ---------------------------------------------------------------------------
// Credentials — injected via --dart-define; no defaults.
// ---------------------------------------------------------------------------
const _needyEmail = String.fromEnvironment('NEEDY_EMAIL');
const _needyPassword = String.fromEnvironment('NEEDY_PASSWORD');
const _volunteerEmail = String.fromEnvironment('VOLUNTEER_EMAIL');
const _volunteerPassword = String.fromEnvironment('VOLUNTEER_PASSWORD');

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

/// Performs the login form flow if the login screen is currently visible.
/// Safe to call even if the app has already navigated past login (e.g. because
/// a valid session token is persisted from a previous run).
Future<void> _loginIfNeeded(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  final emailField = find.byKey(const ValueKey('login_email_field'));

  // If the login screen is not shown, we are already authenticated — skip.
  if (!tester.any(emailField)) return;

  await tester.enterText(emailField, email);
  await tester.enterText(
    find.byKey(const ValueKey('login_password_field')),
    password,
  );
  await tester.tap(find.byKey(const ValueKey('login_submit_button')));

  // Wait for navigation + dashboard data fetch (network-dependent).
  await tester.pumpAndSettle(const Duration(seconds: 10));
}

// ---------------------------------------------------------------------------
// main
// ---------------------------------------------------------------------------

void main() {
  // Must be the very first call before any test code runs.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  if (_needyEmail.isEmpty || _needyPassword.isEmpty || _volunteerEmail.isEmpty || _volunteerPassword.isEmpty) {
    throw StateError(
      'Missing test credentials. Run with --dart-define for NEEDY_EMAIL, '
      'NEEDY_PASSWORD, VOLUNTEER_EMAIL, and VOLUNTEER_PASSWORD. '
      'Example:\n'
      'flutter test integration_test/app_lifecycle_test.dart '
      '--dart-define=NEEDY_EMAIL=... --dart-define=NEEDY_PASSWORD=... '
      '--dart-define=VOLUNTEER_EMAIL=... --dart-define=VOLUNTEER_PASSWORD=...',
    );
  }

  // =========================================================================
  // Group 1 — Auth: Login
  // =========================================================================
  group('Auth — Login', () {
    testWidgets(
      'needy user can log in successfully',
      (tester) async {
        // ── Boot the full app ──────────────────────────────────────────────
        app.main();
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // ── Log in (no-op if session is already active) ────────────────────
        await _loginIfNeeded(
          tester,
          email: _needyEmail,
          password: _needyPassword,
        );

        // ── Verify Individual Dashboard is visible ─────────────────────────
        // Accept either the typed widget or its FAB key as evidence.
        final dashboardByType = find.byType(IndividualDashboard);
        final dashboardByKey = find.byKey(const ValueKey('create_request_fab'));

        expect(
          dashboardByType.evaluate().isNotEmpty || dashboardByKey.evaluate().isNotEmpty,
          isTrue,
          reason: 'IndividualDashboard must be visible after needy user login',
        );
      },
    );
  });

  // =========================================================================
  // Group 2 — Volunteer: Dashboard loads
  // =========================================================================
  group('Volunteer — Dashboard loads', () {
    testWidgets(
      'volunteer dashboard shows search field and request list',
      (tester) async {
        // ── Boot the full app ──────────────────────────────────────────────
        app.main();
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // ── Log in as volunteer (no-op if already authenticated) ───────────
        await _loginIfNeeded(
          tester,
          email: _volunteerEmail,
          password: _volunteerPassword,
        );

        // ── Verify Volunteer Dashboard structure ───────────────────────────
        // The search field appears only once the cubit has emitted Loaded.
        // Give the backend up to 15 s to respond.
        await tester.pumpAndSettle(const Duration(seconds: 15));

        expect(
          find.byType(VolunteerDashboard),
          findsWidgets,
          reason: 'VolunteerDashboard widget must be in the tree after volunteer login',
        );

        // Search field is inside VolunteerDashboardLoaded — wait for it.
        final searchField = find.byKey(const ValueKey('search_field'));
        expect(
          searchField,
          findsOneWidget,
          reason: 'Search TextField must be visible when dashboard data has loaded',
        );

        // Request list may be empty on a clean DB — just verify the widget exists.
        expect(
          find.byKey(const ValueKey('request_list')),
          findsOneWidget,
          reason: 'Request ListView must be present in the widget tree',
        );
      },
    );
  });

  // =========================================================================
  // Group 3 — Individual: Create Request dialog
  // =========================================================================
  group('Individual — Create Request', () {
    testWidgets(
      'needy user can open create request dialog',
      (tester) async {
        // ── Boot the full app ──────────────────────────────────────────────
        app.main();
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // ── Log in as needy user ───────────────────────────────────────────
        await _loginIfNeeded(
          tester,
          email: _needyEmail,
          password: _needyPassword,
        );

        // Allow the dashboard and any data fetch to settle.
        await tester.pumpAndSettle(const Duration(seconds: 10));

        // ── Tap the "Request Help" FAB ─────────────────────────────────────
        final fab = find.byKey(const ValueKey('create_request_fab'));
        expect(fab, findsOneWidget,
            reason: 'Create-request FAB must be visible on Individual Dashboard');

        await tester.tap(fab);
        await tester.pumpAndSettle(const Duration(seconds: 3));

        // ── Verify a dialog is shown ───────────────────────────────────────
        // The dialog is a custom CreateRequestDialog; AlertDialog is its root.
        final dialog = find.byType(AlertDialog);
        final dialogAlt = find.byType(Dialog);

        expect(
          dialog.evaluate().isNotEmpty || dialogAlt.evaluate().isNotEmpty,
          isTrue,
          reason: 'A dialog must appear after tapping the create-request FAB',
        );
      },
    );
  });
}
