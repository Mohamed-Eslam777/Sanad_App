import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/api_service.dart';
import 'package:mobile_app/core/utils/image_utils.dart';

/// Result wrapper for profile operations.
///
/// Encapsulates either a success payload or an error message so the Cubit
/// can react without needing a [BuildContext].
class ProfileResult<T> {
  final T? data;
  final String? errorMessage;
  final bool isBanned;

  const ProfileResult._({this.data, this.errorMessage, this.isBanned = false});

  factory ProfileResult.success([T? data]) =>
      ProfileResult._(data: data);

  factory ProfileResult.failure(String message) =>
      ProfileResult._(errorMessage: message);

  factory ProfileResult.banned() =>
      const ProfileResult._(isBanned: true);

  bool get isSuccess => errorMessage == null && !isBanned;
}

/// Single source of truth for all profile-related network operations.
///
/// Consumed by [ProfileSettingsCubit] and [PublicProfileCubit].
/// No [BuildContext] dependency — pure data layer.
class ProfileRepository {
  final ApiClient _apiClient;

  ProfileRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  // ── Profile Update ──────────────────────────────────────────────────────

  /// Updates phone, password, and/or selfie for [userId].
  ///
  /// Returns [ProfileResult.success] on 200, or [ProfileResult.failure]
  /// with the server error detail.
  Future<ProfileResult<void>> updateProfile({
    required int userId,
    required String currentPhone,
    String? newPhone,
    String? newPassword,
    XFile? selfieFile,
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.updateUserProfileUrl(userId));

      http.Response response;

      if (selfieFile != null) {
        final request = http.MultipartRequest('PUT', uri);

        if (newPhone != null && newPhone != currentPhone) {
          request.fields['phone'] = newPhone;
        }
        if (newPassword != null && newPassword.isNotEmpty) {
          request.fields['password'] = newPassword;
        }

        // Resize + WebP before upload, on every platform (see ImageUtils).
        final original = await selfieFile.readAsBytes();
        final prepared = await ImageUtils.prepare(original);
        final extension = prepared?.extension ?? 'jpg';
        request.files.add(http.MultipartFile.fromBytes(
          'selfie',
          prepared?.bytes ?? original,
          filename:
              'profile_${DateTime.now().millisecondsSinceEpoch}.$extension',
          contentType: MediaType('image', prepared?.mimeSubtype ?? 'jpeg'),
        ));

        final streamed = await _apiClient.send(request);
        response = await http.Response.fromStream(streamed);
      } else {
        final body = <String, dynamic>{};
        if (newPhone != null && newPhone != currentPhone) {
          body['phone'] = newPhone;
        }
        if (newPassword != null && newPassword.isNotEmpty) {
          body['password'] = newPassword;
        }
        response = await _apiClient.put(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        );
      }

      if (response.statusCode == 200) {
        return ProfileResult.success();
      }

      final errorBody = json.decode(response.body);
      return ProfileResult.failure(
        errorBody['detail']?.toString() ?? 'profile_update_failed',
      );
    } catch (_) {
      return ProfileResult.failure('connection_error');
    }
  }

  // ── Delete Account ──────────────────────────────────────────────────────

  /// Permanently deletes the account for [userId].
  Future<ProfileResult<void>> deleteAccount({required int userId}) async {
    try {
      final uri = Uri.parse(ApiConstants.deleteUserUrl(userId));
      final response = await _apiClient.delete(uri);

      if (response.statusCode == 200) {
        return ProfileResult.success();
      }
      return ProfileResult.failure('delete_account_failed');
    } catch (_) {
      return ProfileResult.failure('connection_error');
    }
  }

  // ── Public Profile ──────────────────────────────────────────────────────

  /// Fetches the public profile for [userId].
  ///
  /// Returns a decoded JSON map on success, a ban signal on 403, or an
  /// error message on failure.
  Future<ProfileResult<Map<String, dynamic>>> fetchPublicProfile({
    required int userId,
  }) async {
    try {
      final response = await _apiClient.get(
        Uri.parse(ApiConstants.publicProfileUrl(userId)),
      );

      if (response.statusCode == 403) {
        // Check for ban
        try {
          final body = json.decode(utf8.decode(response.bodyBytes));
          final detail = (body['detail'] ?? '').toString();
          if (detail.contains('حظر')) {
            return ProfileResult.banned();
          }
        } catch (_) {}
        return ProfileResult.failure('forbidden');
      }

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes))
            as Map<String, dynamic>;
        return ProfileResult.success(data);
      }

      return ProfileResult.failure('connection_error');
    } catch (_) {
      return ProfileResult.failure('connection_error');
    }
  }

  // ── Delete Review (admin) ───────────────────────────────────────────────

  /// Deletes a review by [reviewId]. Requires admin headers.
  Future<ProfileResult<void>> deleteReview({required int reviewId}) async {
    try {
      final response = await _apiClient.delete(
        Uri.parse(ApiConstants.deleteReviewUrl(reviewId)),
        headers: ApiConstants.adminHeaders,
      );

      if (response.statusCode == 403) {
        try {
          final body = json.decode(utf8.decode(response.bodyBytes));
          final detail = (body['detail'] ?? '').toString();
          if (detail.contains('حظر')) {
            return ProfileResult.banned();
          }
        } catch (_) {}
      }

      if (response.statusCode == 200) {
        return ProfileResult.success();
      }
      return ProfileResult.failure('delete_review_failed');
    } catch (_) {
      return ProfileResult.failure('connection_error');
    }
  }
}
