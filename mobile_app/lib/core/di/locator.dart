import 'package:get_it/get_it.dart';

import 'package:mobile_app/core/services/api_service.dart';
import 'package:mobile_app/features/accessibility/data/repositories/accessibility_repository.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_cubit.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/admin/data/repositories/report_repository.dart';
import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/login_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/register_cubit.dart';
import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_cubit.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/core/services/location_service.dart';
import 'package:mobile_app/core/services/notification_service.dart';
import 'package:mobile_app/core/services/tts_service.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/core/cubits/locale_cubit.dart';
import 'package:mobile_app/core/cubits/theme_cubit.dart';
import 'package:mobile_app/core/cubits/voice_cubit.dart';

/// Global service locator instance.
final GetIt locator = GetIt.instance;

/// Registers all application-wide dependencies.
///
/// Call once from `main()` before `runApp()`.
/// As features adopt repositories and view-models, register them here.
void setupLocator() {
  // ── Core / Network ──────────────────────────────────────────────────────
  // ApiClient (from api_service.dart) extends http.BaseClient and
  // automatically injects the JWT Bearer token on every request.
  locator.registerLazySingleton<ApiClient>(() => ApiClient());

  // ── Services ────────────────────────────────────────────────────────────
  locator.registerLazySingleton<LocationService>(() => LocationService());
  locator.registerLazySingleton<NotificationService>(() => NotificationService());
  locator.registerLazySingleton<TtsService>(() => TtsService());
  locator.registerLazySingleton<WebSocketService>(() => WebSocketService());

  // ── Repositories ────────────────────────────────────────────────────────
  locator.registerLazySingleton<AccessibilityRepository>(
    () => AccessibilityRepository(),
  );
  locator.registerLazySingleton<AdminRepository>(
    () => AdminRepository(client: locator<ApiClient>()),
  );
  locator.registerLazySingleton<ReportRepository>(
    () => ReportRepository(apiClient: locator<ApiClient>()),
  );
  locator.registerLazySingleton<ProfileRepository>(
    () => ProfileRepository(apiClient: locator<ApiClient>()),
  );
  locator.registerLazySingleton<AuthRepository>(
    () => AuthRepository(),
  );
  // Wire the 401-refresh callback so ApiClient can silently refresh expired
  // access tokens via AuthRepository without a direct construction-time dep.
  locator<ApiClient>().setRefreshCallback(
    () => locator<AuthRepository>().refreshAccessToken(),
  );
  locator.registerLazySingleton<ChatRepository>(
    () => ChatRepository(apiClient: locator<ApiClient>()),
  );
  locator.registerLazySingleton<IndividualRepository>(
    () => IndividualRepository(client: locator<ApiClient>()),
  );
  locator.registerLazySingleton<VolunteerRepository>(
    () => VolunteerRepository(apiClient: locator<ApiClient>()),
  );

  // ── Cubits / ViewModels ─────────────────────────────────────────────────
  // Cross-cutting app-level Cubits (locale, theme, voice) are singletons so
  // every screen shares the same state instance.
  locator.registerLazySingleton<LocaleCubit>(() => LocaleCubit());
  locator.registerLazySingleton<ThemeCubit>(() => ThemeCubit());
  locator.registerLazySingleton<VoiceCubit>(() => VoiceCubit());

  locator.registerFactory<AccessibilityCubit>(
    () => AccessibilityCubit(),
  );
  locator.registerFactory<ProfileSettingsCubit>(
    () => ProfileSettingsCubit(repository: locator<ProfileRepository>()),
  );
  // Note: PublicProfileCubit requires a userId, so it's created inline
  // via BlocProvider at the call site rather than registered here.

  locator.registerFactory<LoginCubit>(
    () => LoginCubit(repository: locator<AuthRepository>()),
  );
  locator.registerFactory<RegisterCubit>(
    () => RegisterCubit(repository: locator<AuthRepository>()),
  );
  locator.registerFactory<ForgotPasswordCubit>(
    () => ForgotPasswordCubit(repository: locator<AuthRepository>()),
  );
}
