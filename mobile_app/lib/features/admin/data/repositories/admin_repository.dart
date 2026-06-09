import 'dart:convert';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/api_service.dart';

class AdminResult<T> {
  final T? data;
  final String? error;
  bool get isSuccess => error == null;

  AdminResult.success(this.data) : error = null;
  AdminResult.failure(this.error) : data = null;
}

class AdminDashboardData {
  final List<dynamic> volunteers;
  final List<dynamic> individuals;
  final Map<String, dynamic> statistics;

  AdminDashboardData({
    required this.volunteers,
    required this.individuals,
    required this.statistics,
  });
}

class AdminRepository {
  final ApiClient _client;

  AdminRepository({ApiClient? client}) : _client = client ?? ApiClient();

  /// Fetches volunteers, individuals, and platform statistics in parallel.
  Future<AdminResult<AdminDashboardData>> fetchDashboardData() async {
    try {
      final headers = ApiConstants.adminHeaders;

      final results = await Future.wait([
        _client.get(Uri.parse(ApiConstants.adminVolunteersWithRatingsUrl), headers: headers),
        _client.get(Uri.parse(ApiConstants.adminIndividualsUrl), headers: headers),
        _client.get(Uri.parse(ApiConstants.adminStatisticsUrl), headers: headers),
      ]);

      final volunteersResponse = results[0];
      final individualsResponse = results[1];
      final statsResponse = results[2];

      if (volunteersResponse.statusCode == 200 &&
          individualsResponse.statusCode == 200 &&
          statsResponse.statusCode == 200) {
        
        final volunteers = json.decode(utf8.decode(volunteersResponse.bodyBytes));
        final individuals = json.decode(utf8.decode(individualsResponse.bodyBytes));
        final statistics = json.decode(utf8.decode(statsResponse.bodyBytes));

        return AdminResult.success(AdminDashboardData(
          volunteers: volunteers,
          individuals: individuals,
          statistics: statistics,
        ));
      } else {
        return AdminResult.failure('فشل في تحميل بيانات لوحة التحكم');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Bans or unbans a user.
  Future<AdminResult<void>> toggleUserStatus(int userId) async {
    try {
      final response = await _client.post(
        Uri.parse(ApiConstants.toggleUserStatusUrl(userId)),
        headers: ApiConstants.adminHeaders,
      );

      if (response.statusCode == 200) {
        return AdminResult.success(null);
      } else {
        return AdminResult.failure('فشل في تغيير حالة المستخدم (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Deletes a user completely from the platform.
  Future<AdminResult<void>> deleteUser(int userId) async {
    try {
      final uri = Uri.parse(ApiConstants.deleteUserUrl(userId));
      final response = await _client.delete(uri, headers: ApiConstants.adminHeaders);

      if (response.statusCode == 200) {
        return AdminResult.success(null);
      } else {
        return AdminResult.failure('فشل في حذف المستخدم (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }

  /// Fetches detailed information for a specific user.
  Future<AdminResult<Map<String, dynamic>>> fetchUserDetails(int userId) async {
    try {
      final response = await _client.get(
        Uri.parse(ApiConstants.adminUserDetailsUrl(userId)),
        headers: ApiConstants.adminHeaders,
      );

      if (response.statusCode == 200) {
        final userDetails = json.decode(utf8.decode(response.bodyBytes));
        return AdminResult.success(userDetails);
      } else {
        return AdminResult.failure('فشل في تحميل تفاصيل المستخدم (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }
  /// Verifies a volunteer account (admin-only).
  Future<AdminResult<void>> verifyVolunteer(int userId) async {
    try {
      final response = await _client.patch(
        Uri.parse(ApiConstants.verifyVolunteerUrl(userId)),
        headers: ApiConstants.adminHeaders,
      );

      if (response.statusCode == 200) {
        return AdminResult.success(null);
      } else {
        return AdminResult.failure('فشل في توثيق المتطوع (${response.statusCode})');
      }
    } catch (e) {
      return AdminResult.failure('خطأ في الاتصال: $e');
    }
  }
}
