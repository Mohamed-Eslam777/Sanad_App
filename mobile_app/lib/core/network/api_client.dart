import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:mobile_app/core/config/app_config.dart';

/// Centralised HTTP client wrapper.
///
/// All API calls should go through this class so that:
/// • Base URL and default headers are applied once.
/// • Error handling and logging live in a single place.
/// • The underlying [http.Client] can be replaced in tests.
class ApiClient {
  final http.Client _httpClient;

  ApiClient({required http.Client httpClient}) : _httpClient = httpClient;

  // ── Helpers ──────────────────────────────────────────────────────────────

  String get _baseUrl => AppConfig.apiBaseUrl;

  Map<String, String> get _defaultHeaders => {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      };

  Uri _uri(String path, {Map<String, String>? queryParams}) {
    final base = Uri.parse(_baseUrl);
    return base.replace(
      path: '${base.path}$path',
      queryParameters: queryParams,
    );
  }

  // ── Public API ──────────────────────────────────────────────────────────

  /// Sends a GET request to [path] (relative to the API base URL).
  Future<http.Response> get(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? queryParams,
  }) async {
    final uri = _uri(path, queryParams: queryParams);
    _log('GET', uri);
    return _httpClient.get(uri, headers: {..._defaultHeaders, ...?headers});
  }

  /// Sends a POST request with a JSON [body].
  Future<http.Response> post(
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final uri = _uri(path);
    _log('POST', uri);
    return _httpClient.post(
      uri,
      headers: {..._defaultHeaders, ...?headers},
      body: body is String ? body : jsonEncode(body),
    );
  }

  /// Sends a PATCH request with a JSON [body].
  Future<http.Response> patch(
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final uri = _uri(path);
    _log('PATCH', uri);
    return _httpClient.patch(
      uri,
      headers: {..._defaultHeaders, ...?headers},
      body: body is String ? body : jsonEncode(body),
    );
  }

  /// Sends a DELETE request.
  Future<http.Response> delete(
    String path, {
    Map<String, String>? headers,
  }) async {
    final uri = _uri(path);
    _log('DELETE', uri);
    return _httpClient.delete(uri, headers: {..._defaultHeaders, ...?headers});
  }

  /// Sends a multipart POST request (for file uploads, form-data, etc.).
  Future<http.StreamedResponse> multipartPost(
    String path, {
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
    Map<String, String>? headers,
  }) async {
    final uri = _uri(path);
    _log('MULTIPART POST', uri);

    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({..._defaultHeaders, ...?headers});

    if (fields != null) request.fields.addAll(fields);
    if (files != null) request.files.addAll(files);

    // Remove Content-Type — MultipartRequest sets it automatically with boundary.
    request.headers.remove('Content-Type');

    return request.send();
  }

  // ── Logging ─────────────────────────────────────────────────────────────

  void _log(String method, Uri uri) {
    if (kDebugMode) {
      debugPrint('🌐 $method $uri');
    }
  }
}
