import 'dart:convert';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/api_service.dart';

/// Lightweight result wrapper for report API calls.
///
/// Originally defined in `admin_repository.dart`; inlined here after the
/// admin feature was removed from mobile so that [ReportRepository] — still
/// needed by the public-profile "report user" flow — stays self-contained.
class AdminResult<T> {
  final T? data;
  final String? error;

  const AdminResult._({this.data, this.error});

  factory AdminResult.success(T data) => AdminResult._(data: data);
  factory AdminResult.failure(String error) => AdminResult._(error: error);

  bool get isSuccess => error == null;
}

/// Repository for all Report-related API calls.
class ReportRepository {
  final ApiClient _apiClient;

  ReportRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  // ── Public ──────────────────────────────────────────────────────────────

  /// Submits a report against [reportedUserId] with the given [reason].
  ///
  /// Corresponds to `POST /reports/`.
  Future<AdminResult<void>> submitReport(
    int reportedUserId,
    String reason,
  ) async {
    try {
      final uri = Uri.parse(ApiConstants.reportsUrl).replace(
        queryParameters: {
          'reported_user_id': reportedUserId.toString(),
          'reason': reason,
        },
      );

      final response = await _apiClient.post(uri, headers: {});

      if (response.statusCode == 201) {
        return AdminResult.success(null);
      } else {
        final body = _tryDecodeBody(response.bodyBytes);
        final detail = body['detail'] ?? 'فشل إرسال البلاغ (${response.statusCode})';
        return AdminResult.failure(detail.toString());
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  // ── Admin ────────────────────────────────────────────────────────────────

  /// Fetches a paginated list of all reports.
  ///
  /// Corresponds to `GET /reports/?skip=&limit=`.
  Future<AdminResult<List<dynamic>>> getReports({
    int skip = 0,
    int limit = 20,
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.reportsUrl).replace(
        queryParameters: {
          'skip': skip.toString(),
          'limit': limit.toString(),
        },
      );

      final response = await _apiClient.get(uri, headers: {});

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes)) as List<dynamic>;
        return AdminResult.success(data);
      } else {
        return AdminResult.failure('فشل تحميل البلاغات (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Marks the report with [reportId] as resolved.
  ///
  /// Corresponds to `PATCH /reports/{id}/resolve`.
  Future<AdminResult<Map<String, dynamic>>> resolveReport(
    int reportId, {
    String? adminNotes,
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.reportResolveUrl(reportId));
      final body = adminNotes != null ? jsonEncode({'admin_notes': adminNotes}) : '{}';

      final response = await _apiClient.patch(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return AdminResult.success(data);
      } else {
        return AdminResult.failure('فشل حل البلاغ (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Marks the report with [reportId] as dismissed.
  ///
  /// Corresponds to `PATCH /reports/{id}/dismiss`.
  Future<AdminResult<Map<String, dynamic>>> dismissReport(
    int reportId, {
    String? adminNotes,
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.reportDismissUrl(reportId));
      final body = adminNotes != null ? jsonEncode({'admin_notes': adminNotes}) : '{}';

      final response = await _apiClient.patch(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return AdminResult.success(data);
      } else {
        return AdminResult.failure('فشل رفض البلاغ (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Map<String, dynamic> _tryDecodeBody(List<int> bytes) {
    try {
      return json.decode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }
}
