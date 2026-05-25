import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/accessibility/logic/cubit/accessibility_cubit.dart';
import 'package:mobile_app/features/accessibility/ui/screens/visually_impaired_screen.dart';
import 'package:mobile_app/features/auth/logic/cubit/login_cubit.dart';
import 'package:mobile_app/features/auth/logic/cubit/register_cubit.dart';
import 'package:mobile_app/features/auth/ui/screens/home_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/login_screen.dart';
import 'package:mobile_app/features/auth/ui/screens/register_screen.dart';
import 'package:mobile_app/features/common/screens/banned_screen.dart';
import 'package:mobile_app/features/individual/ui/screens/individual_dashboard.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_cubit.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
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
