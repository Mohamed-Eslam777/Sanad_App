import 'package:shared_preferences/shared_preferences.dart';

/// Placeholder repository for the accessibility feature.
///
/// The visually-impaired screen currently has no HTTP API calls or persistent
/// local-storage operations. This repository exists to:
///
/// 1. Maintain structural parity with every other migrated feature.
/// 2. Serve as the natural home for future accessibility preferences
///    (e.g. contrast mode, font-size overrides, preferred voice locale)
///    once they are backed by persistent or remote storage.
class AccessibilityRepository {
  static const String _contrastPrefKey = 'accessibility_high_contrast';

  Future<void> saveContrastPreference(bool highContrast) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_contrastPrefKey, highContrast);
  }

  Future<bool> loadContrastPreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_contrastPrefKey) ?? false;
  }
}
