import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_cubit.dart';
import 'package:mobile_app/features/accessibility/ui/screens/visually_impaired_screen.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_cubit.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_cubit.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_dashboard_screen.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_reports_screen.dart';
import 'package:mobile_app/features/admin/ui/screens/admin_user_details_screen.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/login_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/register_cubit.dart';
import 'package:mobile_app/features/auth/ui/screens/forgot_password_otp_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/forgot_password_phone_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/forgot_password_reset_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/home_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/register_screen.dart';
import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_cubit.dart';
import 'package:mobile_app/features/chat/ui/screens/chat_screen.dart';
import 'package:mobile_app/features/common/screens/banned_screen.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_cubit.dart';
import 'package:mobile_app/features/individual/ui/screens/individual_dashboard.dart';
import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_cubit.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_cubit.dart';
import 'package:mobile_app/features/profile/ui/screens/profile_settings_screen.dart';
import 'package:mobile_app/features/profile/ui/screens/public_profile_screen.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_cubit.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_map_cubit.dart';
import 'package:mobile_app/features/volunteer/ui/screens/volunteer_dashboard.dart';
import 'package:mobile_app/features/volunteer/ui/screens/volunteer_map_screen.dart';
import 'package:mobile_app/shared/models/user_model.dart';

/// Centralised route configuration.
///
/// During the migration each screen will be registered here and inline
/// `Navigator.push` calls will be replaced with `context.go(...)`.
/// For now, the existing screens are used directly — no breaking changes.
class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();

  // ── Route names ─────────────────────────────────────────────────────────

  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String visuallyImpaired = '/visually-impaired';
  static const String banned = '/banned';
  static const String forgotPassword = '/forgot-password';
  static const String forgotPasswordOtp = '/forgot-password/otp';
  static const String forgotPasswordReset = '/forgot-password/reset';
  static const String volunteerDashboard = '/volunteer/:userId';
  static const String volunteerMap = '/volunteer/:userId/map';
  static const String chat = '/chat/:requestId';
  static const String adminDashboard = '/admin';
  static const String adminUserDetails = '/admin/users/:userId';
  static const String adminReports = '/admin/reports';
  static const String profileSettings = '/profile/:userId';
  static const String publicProfile = '/public-profile/:userId';

  // ── Router instance ─────────────────────────────────────────────────────

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: home,
    debugLogDiagnostics: true,
    routes: <RouteBase>[
      GoRoute(
        path: home,
        name: 'home',
        builder: (BuildContext context, GoRouterState state) =>
            const HomeScreen(),
      ),
      GoRoute(
        path: login,
        name: 'login',
        builder: (BuildContext context, GoRouterState state) =>
            BlocProvider(
          create: (_) => locator<LoginCubit>(),
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: register,
        name: 'register',
        builder: (BuildContext context, GoRouterState state) =>
            BlocProvider(
          create: (_) => locator<RegisterCubit>(),
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: visuallyImpaired,
        name: 'visuallyImpaired',
        builder: (BuildContext context, GoRouterState state) =>
            BlocProvider(
          create: (_) => locator<AccessibilityCubit>(),
          child: const VisuallyImpairedScreen(),
        ),
      ),
      GoRoute(
        path: banned,
        name: 'banned',
        builder: (BuildContext context, GoRouterState state) =>
            const BannedScreen(),
      ),

      // ──────────────────────────────────────────────────────────────────
      GoRoute(
        path: '/individual/:userId',
        name: 'individualDashboard',
        builder: (BuildContext context, GoRouterState state) {
          final user = state.extra as UserModel;
          return BlocProvider(
            create: (_) => IndividualDashboardCubit(
              repository: locator<IndividualRepository>(),
              wsService: locator<WebSocketService>(),
              currentUser: user,
            )..fetchDashboardData(),
            child: IndividualDashboard(user: user),
          );
        },
      ),
      // ──────────────────────────────────────────────────────────────────

      // ── Forgot Password Flow (3 screens share one ForgotPasswordCubit) ──
      GoRoute(
        path: '/forgot-password',
        name: 'forgotPassword',
        builder: (BuildContext context, GoRouterState state) => BlocProvider(
          create: (_) => locator<ForgotPasswordCubit>(),
          child: const ForgotPasswordPhoneScreen(),
        ),
      ),
      GoRoute(
        path: '/forgot-password/otp',
        name: 'forgotPasswordOtp',
        builder: (BuildContext context, GoRouterState state) {
          final extra = state.extra as Map<String, dynamic>;
          return BlocProvider.value(
            value: extra['cubit'] as ForgotPasswordCubit,
            child: ForgotPasswordOtpScreen(phone: extra['phone'] as String),
          );
        },
      ),
      GoRoute(
        path: '/forgot-password/reset',
        name: 'forgotPasswordReset',
        builder: (BuildContext context, GoRouterState state) {
          final extra = state.extra as Map<String, dynamic>;
          return BlocProvider.value(
            value: extra['cubit'] as ForgotPasswordCubit,
            child: ForgotPasswordResetScreen(
              phone: extra['phone'] as String,
              otpCode: extra['otpCode'] as String,
            ),
          );
        },
      ),

      // ── Volunteer ──────────────────────────────────────────────────────
      GoRoute(
        path: '/volunteer/:userId',
        name: 'volunteerDashboard',
        builder: (BuildContext context, GoRouterState state) {
          final user = state.extra as UserModel;
          return BlocProvider(
            create: (_) => VolunteerDashboardCubit(
              repository: locator<VolunteerRepository>(),
              wsService: locator<WebSocketService>(),
              currentUser: user,
            ),
            child: VolunteerDashboard(user: user),
          );
        },
      ),
      GoRoute(
        path: '/volunteer/:userId/map',
        name: 'volunteerMap',
        builder: (BuildContext context, GoRouterState state) {
          final user = state.extra as UserModel;
          return BlocProvider(
            create: (_) => VolunteerMapCubit(
              repository: locator<VolunteerRepository>(),
              wsService: locator<WebSocketService>(),
              currentUser: user,
            ),
            child: VolunteerMapScreen(volunteer: user),
          );
        },
      ),

      // ── Chat ───────────────────────────────────────────────────────────
      GoRoute(
        path: '/chat/:requestId',
        name: 'chat',
        builder: (BuildContext context, GoRouterState state) {
          final extra = state.extra as Map<String, dynamic>;
          final currentUser = extra['currentUser'] as UserModel;
          final otherUser = extra['otherUser'] as UserModel;
          final requestId = extra['requestId'] as int;
          return BlocProvider(
            create: (_) => ChatCubit(
              repository: locator<ChatRepository>(),
              requestId: requestId,
              currentUserId: currentUser.id,
              otherUserId: otherUser.id,
            ),
            child: ChatScreen(
              requestId: requestId,
              currentUser: currentUser,
              otherUser: otherUser,
            ),
          );
        },
      ),

      // ── Admin ──────────────────────────────────────────────────────────
      GoRoute(
        path: '/admin',
        name: 'adminDashboard',
        builder: (BuildContext context, GoRouterState state) => BlocProvider(
          create: (_) => AdminDashboardCubit(
            repository: locator<AdminRepository>(),
          ),
          child: const AdminDashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/users/:userId',
        name: 'adminUserDetails',
        builder: (BuildContext context, GoRouterState state) {
          final extra = state.extra as Map<String, dynamic>;
          return BlocProvider(
            create: (_) => AdminUserDetailsCubit(
              repository: locator<AdminRepository>(),
              userId: extra['userId'] as int,
            ),
            child: AdminUserDetailsScreen(
              userId: extra['userId'] as int,
              userName: extra['userName'] as String,
            ),
          );
        },
      ),
      GoRoute(
        path: '/admin/reports',
        name: 'adminReports',
        builder: (BuildContext context, GoRouterState state) =>
            const AdminReportsScreen(),
      ),

      // ── Profile ────────────────────────────────────────────────────────
      GoRoute(
        path: '/profile/:userId',
        name: 'profileSettings',
        builder: (BuildContext context, GoRouterState state) {
          final user = state.extra as UserModel;
          return BlocProvider(
            create: (_) => ProfileSettingsCubit(
              repository: locator<ProfileRepository>(),
            ),
            child: ProfileSettingsScreen(user: user),
          );
        },
      ),
      GoRoute(
        path: '/public-profile/:userId',
        name: 'publicProfile',
        builder: (BuildContext context, GoRouterState state) {
          final extra = state.extra as Map<String, dynamic>;
          return BlocProvider(
            create: (_) => PublicProfileCubit(
              repository: locator<ProfileRepository>(),
              userId: extra['userId'] as int,
            ),
            child: PublicProfileScreen(
              userId: extra['userId'] as int,
              currentUserRole: extra['currentUserRole'] as String?,
            ),
          );
        },
      ),
    ],

    // Global error page
    errorBuilder: (BuildContext context, GoRouterState state) => Scaffold(
      body: Center(
        child: Text(
          'Page not found: ${state.uri}',
          style: const TextStyle(fontSize: 18),
        ),
      ),
    ),
  );
}
