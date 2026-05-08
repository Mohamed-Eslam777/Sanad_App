import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Centralised application configuration.
///
/// All values are read from the `assets/app_config.env` file loaded via
/// [flutter_dotenv]. Call [initialize] once from `main()` before `runApp()`.
class AppConfig {
  AppConfig._();

  // ── API ──────────────────────────────────────────────────────────────────

  static String get apiBaseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://127.0.0.1:8000';

  // ── Secrets ──────────────────────────────────────────────────────────────

  static String get googleMapsApiKey =>
      dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  static String get adminPassword => dotenv.env['ADMIN_PASSWORD'] ?? '';
  static String get adminSecret   => dotenv.env['ADMIN_SECRET'] ?? '';

  // ── App metadata ─────────────────────────────────────────────────────────

  static String get appName    => dotenv.env['APP_NAME'] ?? 'Sanad';
  static String get appVersion => dotenv.env['APP_VERSION'] ?? '1.0.0';
  static bool   get isProduction => apiBaseUrl.contains('https://');

  // ── Utilities ────────────────────────────────────────────────────────────

  /// Returns `true` if the backend is reachable.
  static Future<bool> pingServer() async {
    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/docs'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  /// Loads the `.env` asset and logs key config values in debug mode.
  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: 'app_config.env');
      if (kDebugMode) {
        debugPrint('✅ Config loaded — API: $apiBaseUrl');
        debugPrint(
          '✅ Maps Key: ${googleMapsApiKey.isEmpty ? "❌ EMPTY!" : "${googleMapsApiKey.substring(0, 10)}..."}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Could not load app_config.env — using defaults.');
        debugPrint('Error: $e');
      }
    }
  }
}
