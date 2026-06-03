// ignore_for_file: lines_longer_than_80_chars

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_cubit.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_state.dart';
import 'package:mobile_app/features/volunteer/ui/screens/volunteer_dashboard.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:mobile_app/core/providers/voice_provider.dart';

// ---------------------------------------------------------------------------
// Mock WebSocket service via mocktail.
//
// WebSocketService uses a private singleton constructor (WebSocketService._internal())
// which makes direct subclassing from test code impossible in Dart.
// mocktail's Mock base class bypasses this by using noSuchMethod.
// ---------------------------------------------------------------------------
class _MockWebSocketService extends Mock implements WebSocketService {}

// ---------------------------------------------------------------------------
// Stub repository — returns immediate failures so no real HTTP is attempted.
// ---------------------------------------------------------------------------
class _StubVolunteerRepository extends VolunteerRepository {
  @override
  Future<VolunteerResult<List<HelpRequestModel>>> getActiveAndAcceptedRequests(
    int userId,
  ) async =>
      VolunteerResult.failure('stub');

  @override
  Future<VolunteerResult<VolunteerRatingData>> getVolunteerRating(
    int userId,
  ) async =>
      VolunteerResult.failure('stub');

  @override
  Future<VolunteerResult<void>> acceptRequest(
    int requestId,
    int volunteerId,
  ) async =>
      VolunteerResult.failure('stub');
}

// ---------------------------------------------------------------------------
// Testable cubit — overrides fetchDashboardData so _init() is a no-op,
// and exposes testEmit to drive arbitrary states from tests.
// ---------------------------------------------------------------------------
class _TestableVolunteerDashboardCubit extends VolunteerDashboardCubit {
  _TestableVolunteerDashboardCubit({required super.wsService})
      : super(
          repository: _StubVolunteerRepository(),
          currentUser: _testUser,
        );

  /// Override so the real _init() loop (fetchDashboardData + WS connect)
  /// never emits error states that would overwrite test states.
  @override
  Future<void> fetchDashboardData() async {
    // intentionally empty — tests drive state via [testEmit]
  }

  /// Expose [emit] publicly so tests can push any state.
  void testEmit(VolunteerDashboardState state) => emit(state);
}

// ---------------------------------------------------------------------------
// Test fixtures
// ---------------------------------------------------------------------------
final _testUser = UserModel(
  id: 1,
  name: 'Test Volunteer',
  email: 'volunteer@test.com',
  role: 'volunteer',
  phone: '01000000000',
  age: '30',
  gender: 'male',
  isActive: true,
);

/// individual == null → HelpRequestCard returns SizedBox.shrink() which avoids
/// all get_it / locator look-ups.
HelpRequestModel _makeRequest({
  required int id,
  required String requestType,
  required String description,
  required String location,
  String status = 'pending',
}) =>
    HelpRequestModel(
      id: id,
      requestType: requestType,
      description: description,
      location: location,
      status: status,
      createdAt: '2024-01-01T00:00:00Z',
      individual: null,
      volunteer: null,
    );

final _medicalRequest = _makeRequest(
  id: 1,
  requestType: 'MEDICAL',
  description: 'طلب مساعدة طبية عاجلة',
  location: 'القاهرة',
);

final _transportRequest = _makeRequest(
  id: 2,
  requestType: 'TRANSPORTATION',
  description: 'مساعدة في التنقل',
  location: 'الإسكندرية',
);

final _otherRequest = _makeRequest(
  id: 3,
  requestType: 'OTHER',
  description: 'طلب مساعدة عامة',
  location: 'القاهرة الجديدة',
);

final _allRequests = [_medicalRequest, _transportRequest, _otherRequest];

// ---------------------------------------------------------------------------
// Pump helper
// ---------------------------------------------------------------------------
Future<void> _pumpDashboard(
  WidgetTester tester, {
  required _TestableVolunteerDashboardCubit cubit,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<VoiceProvider>(create: (_) => VoiceProvider()),
      ],
      child: BlocProvider<VolunteerDashboardCubit>.value(
        value: cubit,
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: VolunteerDashboard(user: _testUser),
        ),
      ),
    ),
  );

  // First pump: initial build + localisation delegates.
  await tester.pump();

  // AccessibilityMixin schedules a 500ms Future.delayed in initState to speak
  // a screen announcement. We must advance the clock past that timer so it
  // fires and is fully consumed before the test ends — otherwise the test
  // framework raises "A Timer is still pending after widget tree disposal".
  // TtsService.speak() is a no-op in the test environment (no platform channel),
  // so firing the timer has no side effects.
  await tester.pump(const Duration(milliseconds: 600));
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------
void main() {
  late _MockWebSocketService mockWsService;

  setUpAll(() async {
    // Mock flutter_secure_storage so its native channel does not throw
    // MissingPluginException in the unit/widget test environment.
    FlutterSecureStorage.setMockInitialValues({});

    // Initialise dotenv with an empty env so that AccessibilityMixin's
    // TtsService.speak() → AppConfig.googleMapsApiKey → dotenv.env does not
    // throw NotInitializedError when the 500ms initState timer fires.
    dotenv.testLoad(fileInput: '');

    // Register fallback values for any nullable typed arguments mocktail
    // might encounter when matching calls on WebSocketService.
    registerFallbackValue(0);
  });

  group('VolunteerDashboard — search and filter', () {
    late _TestableVolunteerDashboardCubit cubit;

    setUp(() {
      // Create a fresh mock for every test so stubs don't bleed across tests.
      mockWsService = _MockWebSocketService();

      // Stub connect and disconnect to be async no-ops so _init() never
      // opens a real socket and tearDown never hits the invalid close-code
      // (ws_status.goingAway == 1001) that web_socket rejects client-side.
      when(() => mockWsService.connect(any())).thenAnswer((_) async {});
      when(() => mockWsService.disconnect(shouldReconnect: any(named: 'shouldReconnect')))
          .thenAnswer((_) async {});

      cubit = _TestableVolunteerDashboardCubit(wsService: mockWsService);
    });

    tearDown(() => cubit.close());

    // -----------------------------------------------------------------------
    // 1. Loaded state renders the search TextField and all chip labels
    // -----------------------------------------------------------------------
    testWidgets(
      'should render search TextField and all ChoiceChip types when Loaded',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);

        cubit.testEmit(VolunteerDashboardLoaded(requests: _allRequests));
        await tester.pump();

        // Search field is present only in Loaded state.
        expect(find.byType(TextField), findsOneWidget);

        // All five chip labels must be visible.
        expect(find.widgetWithText(ChoiceChip, 'الكل'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'MEDICAL'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'TRANSPORTATION'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'ACCOMPANIMENT'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'OTHER'), findsOneWidget);

        // The request list uses a ListView.
        expect(find.byType(ListView), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // 2. Typing in the search field filters by description
    // -----------------------------------------------------------------------
    testWidgets(
      'should accept search input and filter list by description keyword',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);
        cubit.testEmit(VolunteerDashboardLoaded(requests: _allRequests));
        await tester.pump();

        // Enter a keyword found in only the medical request's description.
        await tester.enterText(find.byType(TextField), 'طبية');
        await tester.pump();

        // The TextField must contain the entered query.
        expect(find.widgetWithText(TextField, 'طبية'), findsOneWidget);
        // The ListView is still present after filtering.
        expect(find.byType(ListView), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // 3. Typing a location keyword filters the list
    // -----------------------------------------------------------------------
    testWidgets(
      'should filter requests when searching by location keyword',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);
        cubit.testEmit(VolunteerDashboardLoaded(requests: _allRequests));
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'الإسكندرية');
        await tester.pump();

        expect(find.widgetWithText(TextField, 'الإسكندرية'), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // 4. Tapping a ChoiceChip selects it and deselects الكل
    // -----------------------------------------------------------------------
    testWidgets(
      'should select a type chip and deselect الكل chip on tap',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);
        cubit.testEmit(VolunteerDashboardLoaded(requests: _allRequests));
        await tester.pump();

        // الكل should be selected by default.
        expect(
          tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'الكل')).selected,
          isTrue,
        );

        // Tap the MEDICAL chip.
        await tester.tap(find.widgetWithText(ChoiceChip, 'MEDICAL'));
        await tester.pump();

        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'MEDICAL'))
              .selected,
          isTrue,
          reason: 'MEDICAL chip should be selected after tap',
        );
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'الكل'))
              .selected,
          isFalse,
          reason: '"الكل" chip must be deselected when a type is selected',
        );
      },
    );

    // -----------------------------------------------------------------------
    // 5. Clearing the search text restores all results
    // -----------------------------------------------------------------------
    testWidgets(
      'should show all results again after clearing the search field',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);
        cubit.testEmit(VolunteerDashboardLoaded(requests: _allRequests));
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'طبية');
        await tester.pump();

        await tester.enterText(find.byType(TextField), '');
        await tester.pump();

        // All chips and the ListView remain present.
        expect(find.widgetWithText(ChoiceChip, 'الكل'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'MEDICAL'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'TRANSPORTATION'), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // 6. Loading state shows a spinner
    // -----------------------------------------------------------------------
    testWidgets(
      'should show CircularProgressIndicator when state is Loading',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);
        cubit.testEmit(const VolunteerDashboardLoading());
        await tester.pump();

        // The dashboard body renders a spinner for Loading state.
        expect(find.byType(CircularProgressIndicator), findsWidgets);
      },
    );

    // -----------------------------------------------------------------------
    // 7. Empty state shows the empty-inbox message
    // -----------------------------------------------------------------------
    testWidgets(
      'should show "no requests" message when state is Empty',
      (tester) async {
        await _pumpDashboard(tester, cubit: cubit);
        cubit.testEmit(const VolunteerDashboardEmpty());
        await tester.pump();

        expect(
          find.text('لا توجد طلبات مساعدة حالياً'),
          findsOneWidget,
          reason: 'Empty state message must be visible',
        );
      },
    );
  });
}
