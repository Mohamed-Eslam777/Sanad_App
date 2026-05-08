import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'package:mobile_app/core/navigation/app_router.dart';
import 'package:mobile_app/core/providers/locale_provider.dart';
import 'package:mobile_app/core/providers/theme_provider.dart';
import 'package:mobile_app/core/providers/voice_provider.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Root application widget.
///
/// Wraps the widget tree with:
///  1. Provider-based dependencies (locale, theme, voice) — legacy, kept for
///     backward compatibility until features are migrated to Cubit.
///  2. [MultiBlocProvider] — currently empty; Cubits will be registered here
///     as features are refactored.
///  3. [MaterialApp.router] backed by [GoRouter] for declarative navigation.
class SanadApp extends StatelessWidget {
  const SanadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => VoiceProvider()),
      ],
      child: MultiBlocProvider(
        providers: const [
          // ── Register global Cubits/Blocs here as features migrate ──
          // BlocProvider<AuthCubit>(create: (_) => locator<AuthCubit>()),
        ],
        child: Builder(
          builder: (context) {
            final localeProvider = context.watch<LocaleProvider>();
            final themeProvider = context.watch<ThemeProvider>();

            return MaterialApp.router(
              title: 'Sanad',
              debugShowCheckedModeBanner: false,

              // ── Theme ───────────────────────────────────────────────
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeProvider.themeMode,

              // ── Locale ──────────────────────────────────────────────
              locale: localeProvider.locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [
                Locale('en'),
                Locale('ar'),
              ],

              // ── Routing ─────────────────────────────────────────────
              routerConfig: AppRouter.router,
            );
          },
        ),
      ),
    );
  }
}
