import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:mobile_app/core/cubits/locale_cubit.dart';
import 'package:mobile_app/core/cubits/theme_cubit.dart';
import 'package:mobile_app/core/cubits/voice_cubit.dart';
import 'package:mobile_app/core/navigation/app_router.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

/// Root application widget.
///
/// Wraps the widget tree with:
///  1. [MultiBlocProvider] — provides [LocaleCubit], [ThemeCubit], and
///     [VoiceCubit] as singletons for the entire widget tree.
///  2. [MaterialApp.router] backed by [GoRouter] for declarative navigation.
class SanadApp extends StatelessWidget {
  const SanadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
        BlocProvider<VoiceCubit>(create: (_) => VoiceCubit()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, LocaleState>(
            builder: (context, localeState) {
              return MaterialApp.router(
                title: 'Sanad',
                debugShowCheckedModeBanner: false,

                // ── Theme ───────────────────────────────────────────────
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,

                // ── Locale ──────────────────────────────────────────────
                locale: localeState.locale,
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
          );
        },
      ),
    );
  }
}
