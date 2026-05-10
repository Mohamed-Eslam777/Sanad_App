import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import 'package:mobile_app/core/network/api_client.dart';
import 'package:mobile_app/features/accessibility/data/repositories/accessibility_repository.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_cubit.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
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

/// Global service locator instance.
final GetIt locator = GetIt.instance;

/// Registers all application-wide dependencies.
///
/// Call once from `main()` before `runApp()`.
/// As features adopt repositories and view-models, register them here.
void setupLocator() {
  // ── Core / Network ──────────────────────────────────────────────────────
  locator.registerLazySingleton<http.Client>(() => http.Client());
  locator.registerLazySingleton<ApiClient>(
    () => ApiClient(httpClient: locator<http.Client>()),
  );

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
    () => AdminRepository(),
  );
  locator.registerLazySingleton<ProfileRepository>(
    () => ProfileRepository(),
  );
  locator.registerLazySingleton<AuthRepository>(
    () => AuthRepository(),
  );
  locator.registerLazySingleton<ChatRepository>(
    () => ChatRepository(),
  );
  locator.registerLazySingleton<IndividualRepository>(
    () => IndividualRepository(),
  );
  locator.registerLazySingleton<VolunteerRepository>(
    () => VolunteerRepository(),
  );

  // ── Cubits / ViewModels ─────────────────────────────────────────────────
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
