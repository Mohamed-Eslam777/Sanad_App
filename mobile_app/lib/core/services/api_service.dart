import 'package:flutter/material.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:mobile_app/features/common/screens/banned_screen.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/core/navigation/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A custom HTTP client that automatically injects the JWT Bearer token into every request.
class ApiClient extends http.BaseClient {
  final http.Client _inner;

  /// Endpoints that are publicly accessible and must NOT trigger logout on 401.
  static const List<String> _publicEndpoints = [
    '/register/',
    '/login/',
    '/auth/verify-otp',
    '/auth/forgot-password',
    '/auth/reset-password',
  ];

  ApiClient({http.Client? client}) : _inner = client ?? http.Client();

  static const _storage = FlutterSecureStorage();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final token = await _storage.read(key: 'access_token');
    
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    final response = await _inner.send(request);
    
    // Globally handle 401 token expiration — but skip public endpoints
    if (response.statusCode == 401) {
      final path = request.url.path;
      final isPublic = _publicEndpoints.any((e) => path.contains(e));
      if (isPublic) return response; // Don't logout on public endpoint 401

      // Trigger logout to clear expired token
      await locator<AuthRepository>().logout();
      // Redirect to login using the global navigator key
      AppRouter.rootNavigatorKey.currentContext?.go(AppRouter.login);
    }
    
    return response;
  }
}

/// Wraps every API response and handles the global ban (403) case.
/// Call [ApiService.handleBanCheck] after any http call to auto-redirect
/// banned users to BannedScreen and display the Arabic message.
class ApiService {
  ApiService._();

  static const String _banDetail = 'لقد تم حظر حسابك لسوء سلوكك';

  /// Returns true if the response is a ban response (403 with the ban message).
  /// If banned, shows an alert and navigates to BannedScreen.
  /// Returns false otherwise so the caller can continue normal error handling.
  static bool handleBanCheck(
    BuildContext context,
    http.Response response,
  ) {
    if (response.statusCode == 403) {
      try {
        final body = json.decode(utf8.decode(response.bodyBytes));
        final detail = body['detail'] ?? '';
        if (detail == _banDetail || (detail as String).contains('حظر')) {
          _showBanDialog(context);
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  static void _showBanDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(
          AppLocalizations.of(context)!.banDialogTitle,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          AppLocalizations.of(context)!.banReasonShort,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 16),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const BannedScreen()),
                (route) => false,
              );
            },
            child: Text(
              AppLocalizations.of(context)!.okButton,
              style: const TextStyle(fontFamily: 'Cairo', color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}