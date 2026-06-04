import 'package:flutter/material.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:mobile_app/core/config/api_constants.dart';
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
    '/auth/refresh',
    '/auth/logout',
  ];

  ApiClient({http.Client? client}) : _inner = client ?? http.Client();

  static const _storage = FlutterSecureStorage();

  /// Callback wired by [setupLocator] so ApiClient can trigger token refresh
  /// without creating a direct dependency on [AuthRepository] at construction.
  Future<bool> Function()? _onTokenRefresh;

  /// Registers the refresh callback. Call once from [setupLocator] after both
  /// [ApiClient] and [AuthRepository] singletons are registered.
  void setRefreshCallback(Future<bool> Function() callback) {
    _onTokenRefresh = callback;
  }

  // ── Token helpers ────────────────────────────────────────────────────────

  /// Persists a new refresh token to secure storage.
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: 'refresh_token', value: token);
  }

  /// Deletes both [access_token] and [refresh_token] from secure storage.
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: 'access_token'),
      _storage.delete(key: 'refresh_token'),
    ]);
  }

  // ── Refresh-aware HTTP helpers ───────────────────────────────────────────

  /// Wraps an HTTP call with a single 401 → refresh → retry cycle.
  ///
  /// Only retries when [_onTokenRefresh] is set and the refresh succeeds.
  Future<http.Response> _withRefresh(
    Future<http.Response> Function() call,
  ) async {
    final response = await call();
    if (response.statusCode == 401 && _onTokenRefresh != null) {
      final refreshed = await _onTokenRefresh!();
      if (refreshed) return await call();
    }
    return response;
  }

  /// Attempts a token refresh using a **plain** [http.post] that does NOT
  /// go through [send] or [_withRefresh], preventing any recursive retry loop.
  ///
  /// Returns `true` and persists the new tokens on success.
  /// Returns `false` and clears both tokens on failure.
  Future<bool> _tryRefreshViaPlainHttp() async {
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (refreshToken == null) return false;

    try {
      // Deliberately use the raw http package — NOT `this` or `_inner` —
      // so this call is fully outside the BaseClient interceptor chain.
      final refreshResponse = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      );

      if (refreshResponse.statusCode == 200) {
        final data = jsonDecode(refreshResponse.body) as Map<String, dynamic>;
        if (data['access_token'] != null) {
          await _storage.write(
            key: 'access_token',
            value: data['access_token'] as String,
          );
        }
        if (data['refresh_token'] != null) {
          await _storage.write(
            key: 'refresh_token',
            value: data['refresh_token'] as String,
          );
        }
        return true;
      }
    } catch (_) {
      // Network failure — fall through to clearTokens
    }

    // Refresh token is expired or invalid — wipe everything.
    await clearTokens();
    return false;
  }

  /// Sends a JSON body POST request to [endpoint] (relative path).
  ///
  /// Automatically injects the Bearer token. Pass an explicit [token] to
  /// override the one read from secure storage (e.g. for the logout call).
  Future<http.Response> postJson(
    String endpoint,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    return _withRefresh(() async {
      final storedToken = token ?? await _storage.read(key: 'access_token');
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      return http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          if (storedToken != null && storedToken.isNotEmpty)
            'Authorization': 'Bearer $storedToken',
        },
        body: jsonEncode(body),
      );
    });
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final token = await _storage.read(key: 'access_token');

    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final response = await _inner.send(request);

    // Globally handle 401 token expiration — but skip public endpoints.
    if (response.statusCode == 401) {
      final path = request.url.path;
      final isPublic = _publicEndpoints.any((e) => path.contains(e));
      if (isPublic) return response; // Don't touch tokens on public-endpoint 401

      // ── Single refresh attempt (no loop possible) ──────────────────────
      // _tryRefreshViaPlainHttp uses raw http.post — NOT this interceptor —
      // so a failed refresh cannot re-enter send() and loop infinitely.
      final refreshed = await _tryRefreshViaPlainHttp();
      if (refreshed) {
        // Retry the original request exactly ONCE with the new access token.
        final newToken = await _storage.read(key: 'access_token');
        // BaseRequest cannot be resent; clone it as a new Request.
        final retryRequest = http.Request(request.method, request.url)
          ..headers.addAll(request.headers)
          ..headers['Authorization'] = 'Bearer ${newToken ?? ''}';
        if (request is http.Request && request.body.isNotEmpty) {
          retryRequest.body = request.body;
        }
        return _inner.send(retryRequest);
      }

      // Refresh failed — clear session and redirect to login.
      await locator<AuthRepository>().logout();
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