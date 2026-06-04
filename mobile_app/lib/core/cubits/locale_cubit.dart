import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── State ────────────────────────────────────────────────────────────────────

class LocaleState {
  final Locale locale;

  const LocaleState({required this.locale});

  bool get isArabic => locale.languageCode == 'ar';
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

/// Manages the app locale and persists it across sessions.
///
/// Replaces [LocaleProvider]. Consumers use [BlocBuilder] or
/// [context.read<LocaleCubit>().setLocale()] to interact.
class LocaleCubit extends Cubit<LocaleState> {
  LocaleCubit() : super(const LocaleState(locale: Locale('en'))) {
    _loadPersistedLocale();
  }

  /// Loads the previously-selected language from [SharedPreferences]
  /// and emits the restored state. Called once on construction.
  Future<void> _loadPersistedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('language_code') ?? 'en';
    emit(LocaleState(locale: Locale(code)));
  }

  /// Switches the app locale to [locale] and persists the choice.
  ///
  /// Only 'en' and 'ar' are supported; other codes are silently ignored.
  Future<void> setLocale(Locale locale) async {
    if (!['en', 'ar'].contains(locale.languageCode)) return;
    emit(LocaleState(locale: locale));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', locale.languageCode);
  }
}
