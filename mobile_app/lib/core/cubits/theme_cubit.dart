import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the app [ThemeMode] and persists it across sessions.
///
/// Uses [ThemeMode] directly as the Cubit state — no wrapper class needed.
/// Replaces [ThemeProvider]. Consumers use [BlocBuilder<ThemeCubit, ThemeMode>].
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.light) {
    _loadPersistedTheme();
  }

  /// Convenience getter matching the old [ThemeProvider.isDark] API.
  bool get isDark => state == ThemeMode.dark;

  /// Loads the persisted theme preference from [SharedPreferences].
  Future<void> _loadPersistedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('theme_mode');
    if (saved == 'dark') emit(ThemeMode.dark);
  }

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark].
  Future<void> toggleTheme() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(next);
    await _persist(next);
  }

  /// Explicitly sets dark mode on or off. No-op if the value is unchanged.
  Future<void> setDark(bool value) async {
    final next = value ? ThemeMode.dark : ThemeMode.light;
    if (state == next) return;
    emit(next);
    await _persist(next);
  }

  Future<void> _persist(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'theme_mode',
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
