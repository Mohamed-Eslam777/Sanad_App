import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:mobile_app/core/config/api_constants.dart';

/// Result returned by [RequestService.submitHelpRequest]
class SubmitResult {
  final bool success;
  final int? requestId;
  final String? error;

  const SubmitResult.ok(this.requestId)
      : success = true,
        error = null;

  const SubmitResult.fail(this.error)
      : success = false,
        requestId = null;
}

/// Handles creating help requests — bridges the voice/location flow
/// to the existing /help-requests/ backend endpoint.
class RequestService {
  static final RequestService _instance = RequestService._internal();
  factory RequestService() => _instance;
  RequestService._internal();

  /// Submit a help request with GPS coordinates and voice-transcribed text.
  ///
  /// [userId]    — the individual's user ID
  /// [lat]/[lng] — GPS coordinates captured at request time
  /// [text]      — Arabic text from STT (used as description)
  /// [requestType] — optional category label (defaults to "مساعدة صوتية")
  Future<SubmitResult> submitHelpRequest({
    required int userId,
    required double lat,
    required double lng,
    required String text,
    String requestType = 'مساعدة صوتية',
    String location = '',
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.createHelpRequestUrl);
      final request = http.MultipartRequest('POST', uri);

      request.fields['individual_id'] = userId.toString();
      request.fields['request_type']  = requestType;
      request.fields['description']   = text;
      request.fields['location']      = location.isNotEmpty ? location : 'موقع GPS';
      request.fields['latitude']      = lat.toString();
      request.fields['longitude']     = lng.toString();

      final streamed = await request.send().timeout(const Duration(seconds: 10));
      final body     = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        final data      = json.decode(body);
        final requestId = data['request_id'] as int?;
        if (kDebugMode) print('✅ Request created — ID: $requestId');
        return SubmitResult.ok(requestId);
      }

      // Parse Arabic error from backend
      String errorMsg = 'فشل إرسال الطلب (${streamed.statusCode})';
      try {
        errorMsg = json.decode(body)['detail'] ?? errorMsg;
      } catch (_) {}

      if (kDebugMode) print('❌ Submit failed: $errorMsg');
      return SubmitResult.fail(errorMsg);
    } catch (e) {
      if (kDebugMode) print('❌ RequestService error: $e');
      return SubmitResult.fail('تعذّر الاتصال بالخادم');
    }
  }
}
