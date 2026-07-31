import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/api_service.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

class IndividualResult<T> {
  final T? data;
  final String? error;
  bool get isSuccess => error == null;

  IndividualResult.success(this.data) : error = null;
  IndividualResult.failure(this.error) : data = null;
}

class IndividualRepository {
  final ApiClient _client;

  IndividualRepository({ApiClient? client}) : _client = client ?? ApiClient();

  /// Fetches the current individual's help requests.
  Future<IndividualResult<List<HelpRequestModel>>> fetchMyRequests(
    int individualId,
  ) async {
    try {
      final uri = Uri.parse(ApiConstants.myRequestsUrl);
      final response = await _client.get(uri);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        final requests = data
            .map((json) => HelpRequestModel.fromJson(json))
            .toList();
        return IndividualResult.success(requests);
      } else {
        return IndividualResult.failure(
          'فشل في تحميل الطلبات (${response.statusCode})',
        );
      }
    } catch (e) {
      return IndividualResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Submits a new help request.
  Future<IndividualResult<void>> createHelpRequest({
    required int individualId,
    required String requestType,
    required String description,
    required String location,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.createHelpRequestUrl);
      var request = http.MultipartRequest("POST", uri);

      request.fields['request_type'] = requestType;
      request.fields['description'] = description;
      request.fields['location'] = location;

      if (latitude != null && longitude != null) {
        request.fields['latitude'] = latitude.toString();
        request.fields['longitude'] = longitude.toString();
      }

      var response = await _client.send(request);

      if (response.statusCode == 200) {
        return IndividualResult.success(null);
      } else {
        return IndividualResult.failure(
          'فشل في إنشاء الطلب (${response.statusCode})',
        );
      }
    } catch (e) {
      return IndividualResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Cancels an existing help request.
  Future<IndividualResult<void>> cancelRequest(
    int requestId,
    int individualId,
  ) async {
    try {
      final uri = Uri.parse(ApiConstants.cancelRequestUrl(requestId));
      var request = http.MultipartRequest("PATCH", uri);

      var response = await _client.send(request);

      if (response.statusCode == 200) {
        return IndividualResult.success(null);
      } else {
        return IndividualResult.failure(
          'فشل في إلغاء الطلب (${response.statusCode})',
        );
      }
    } catch (e) {
      return IndividualResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Responds to a volunteer's offer (action = 'accept' or 'reject').
  Future<IndividualResult<void>> respondToVolunteer(
    int requestId,
    String action,
  ) async {
    try {
      final uri = Uri.parse(ApiConstants.respondToVolunteerUrl(requestId));
      var request = http.MultipartRequest("POST", uri);
      request.fields['action'] = action;

      var response = await _client.send(request);

      if (response.statusCode == 200) {
        return IndividualResult.success(null);
      } else {
        return IndividualResult.failure(
          'فشل في الاستجابة للمتطوع (${response.statusCode})',
        );
      }
    } catch (e) {
      return IndividualResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Marks a request as completed.
  Future<IndividualResult<void>> completeRequest(int requestId) async {
    try {
      final uri = Uri.parse(ApiConstants.completeRequestUrl(requestId));
      var response = await _client.post(uri);

      if (response.statusCode == 200) {
        return IndividualResult.success(null);
      } else {
        return IndividualResult.failure(
          'فشل في إنهاء الطلب (${response.statusCode})',
        );
      }
    } catch (e) {
      return IndividualResult.failure('خطأ في الاتصال: $e');
    }
  }
}
