import 'package:flutter/material.dart';

import 'package:mobile_app/app.dart';
import 'package:mobile_app/core/config/app_config.dart';
import 'package:mobile_app/core/di/locator.dart';

/// Application entry point — kept deliberately thin.
///
/// Responsibilities:
///  1. Ensure Flutter bindings are initialised.
///  2. Load environment configuration (dotenv).
///  3. Wire up the service locator (get_it).
///  4. Launch the root widget.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables from assets/app_config.env
  try {
    await AppConfig.initialize();
  } catch (e, stack) {
    debugPrint('⚠️ AppConfig.initialize() failed: $e');
    debugPrint('$stack');
  }

  // Register global dependencies
  setupLocator();

  runApp(const SanadApp());
}
