import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/di/locator.dart';
import 'package:mobile_app/core/services/api_service.dart';
import 'package:mobile_app/core/utils/image_utils.dart';

/// Generic result wrapper for auth operations.
///
/// Encapsulates either a success payload or an error message so Cubits
/// can react without needing a [BuildContext].
class AuthResult<T> {
  final T? data;
  final String? errorMessage;
  final bool isBanned;

  const AuthResult._({this.data, this.errorMessage, this.isBanned = false});

  factory AuthResult.success([T? data]) => AuthResult._(data: data);
  factory AuthResult.failure(String message) =>
      AuthResult._(errorMessage: message);
  factory AuthResult.banned() => const AuthResult._(isBanned: true);

  bool get isSuccess => errorMessage == null && !isBanned;
}

/// Single source of truth for all authentication network operations.
///
/// Consumed by [LoginCubit], [RegisterCubit], and [ForgotPasswordCubit].
/// No [BuildContext] dependency — pure data layer.
class AuthRepository {
  static const _storage = FlutterSecureStorage();

  static MediaType _resolveMediaType(String ext) {
    const map = {
      'jpg': 'jpeg',
      'jpeg': 'jpeg',
      'png': 'png',
      'webp': 'webp',
    };
    return MediaType('image', map[ext] ?? 'jpeg');
  }

  // ── Login ───────────────────────────────────────────────────────────────

  /// Logs in with [email] and [password].
  ///
  /// Returns a decoded JSON map on success containing user data,
  /// a ban signal, or an error message.
  Future<AuthResult<Map<String, dynamic>>> login({
    required String email,
    required String password,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.loginUrl),
      );
      request.fields['email'] = email;
      request.fields['password'] = password;

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = json.decode(responseBody) as Map<String, dynamic>;
        if (data['status'] == 'banned') {
          return AuthResult.banned();
        }
        
        if (data['access_token'] != null) {
          await _storage.write(key: 'access_token', value: data['access_token']);
        }
        if (data['refresh_token'] != null) {
          await _storage.write(key: 'refresh_token', value: data['refresh_token']);
        }
        
        return AuthResult.success(data);
      }

      return AuthResult.failure('login_failed');
    } catch (_) {
      return AuthResult.failure('connection_error');
    }
  }

  // ── Register ────────────────────────────────────────────────────────────

  /// Registers a new user with the given form data and image files.
  Future<AuthResult<void>> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String phone,
    required String age,
    required String gender,
    required String disabilityType,
    required XFile idCardImage,
    required XFile selfieImage,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.registerUrl),
      );
      request.fields['name'] = name;
      request.fields['email'] = email;
      request.fields['password'] = password;
      request.fields['role'] = role;
      request.fields['phone'] = phone;
      request.fields['age'] = age;
      request.fields['gender'] = gender;
      request.fields['disability_type'] = disabilityType;

      final idCardExt = idCardImage.name.split('.').last.toLowerCase();
      final selfieExt = selfieImage.name.split('.').last.toLowerCase();

      // Compress images before upload to save bandwidth and server disk space.
      // Falls back to original bytes if compression fails or is unsupported.
      final compressedIdCard =
          await ImageUtils.compressImage(File(idCardImage.path));
      final compressedSelfie =
          await ImageUtils.compressImage(File(selfieImage.path));

      final idCardBytes = compressedIdCard != null
          ? await compressedIdCard.readAsBytes()
          : await idCardImage.readAsBytes();
      final selfieBytes = compressedSelfie != null
          ? await compressedSelfie.readAsBytes()
          : await selfieImage.readAsBytes();

      // Use .jpg extension for compressed output; keep original ext on fallback.
      final uploadIdCardExt =
          compressedIdCard != null ? 'jpg' : idCardExt;
      final uploadSelfieExt =
          compressedSelfie != null ? 'jpg' : selfieExt;

      request.files.add(http.MultipartFile.fromBytes(
        'id_card',
        idCardBytes,
        filename: 'id_card.$uploadIdCardExt',
        contentType: _resolveMediaType(uploadIdCardExt),
      ));
      request.files.add(http.MultipartFile.fromBytes(
        'selfie',
        selfieBytes,
        filename: 'selfie.$uploadSelfieExt',
        contentType: _resolveMediaType(uploadSelfieExt),
      ));

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
        return AuthResult.success();
      }
      debugPrint('REGISTER ERROR: ${streamedResponse.statusCode} — $responseBody');
      return AuthResult.failure('register_failed');
    } catch (e) {
      debugPrint('REGISTER ERROR: exception — $e');
      return AuthResult.failure('connection_error');
    }
  }

  // ── Forgot Password: Send OTP ───────────────────────────────────────────

  /// Sends an OTP to the given [phone] number.
  Future<AuthResult<String>> sendOtp({required String phone}) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.forgotPasswordUrl),
      );
      request.fields['phone_number'] = phone;

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = json.decode(responseBody);
        return AuthResult.success(
          data['message']?.toString() ?? 'otp_sent',
        );
      }

      final data = json.decode(responseBody);
      return AuthResult.failure(
        data['detail']?.toString() ?? 'send_otp_failed',
      );
    } catch (_) {
      return AuthResult.failure('connection_error');
    }
  }

  // ── Forgot Password: Verify OTP ────────────────────────────────────────

  /// Verifies the [otpCode] for the given [phone] number.
  Future<AuthResult<void>> verifyOtp({
    required String phone,
    required String otpCode,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.verifyOtpUrl),
      );
      request.fields['phone_number'] = phone;
      request.fields['otp_code'] = otpCode;

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        return AuthResult.success();
      }

      final data = json.decode(responseBody);
      return AuthResult.failure(
        data['detail']?.toString() ?? 'invalid_otp',
      );
    } catch (_) {
      return AuthResult.failure('connection_error');
    }
  }

  // ── Forgot Password: Reset Password ────────────────────────────────────

  /// Resets the password for the given [phone] + [otpCode] combination.
  Future<AuthResult<String>> resetPassword({
    required String phone,
    required String otpCode,
    required String newPassword,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.resetPasswordUrl),
      );
      request.fields['phone_number'] = phone;
      request.fields['otp_code'] = otpCode;
      request.fields['new_password'] = newPassword;

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = json.decode(responseBody);
        return AuthResult.success(
          data['message']?.toString() ?? 'password_reset_success',
        );
      }

      final data = json.decode(responseBody);
      return AuthResult.failure(
        data['detail']?.toString() ?? 'reset_failed',
      );
    } catch (_) {
      return AuthResult.failure('connection_error');
    }
  }

  // ── Token Refresh ─────────────────────────────────────────────────────

  /// Exchanges the stored refresh token for a new access + refresh token pair.
  ///
  /// Returns `true` on success (new tokens are persisted). Returns `false`
  /// when no refresh token is stored or the server rejects the token.
  Future<bool> refreshAccessToken() async {
    try {
      final refreshToken = await _storage.read(key: 'refresh_token');
      if (refreshToken == null) return false;
      final response = await locator<ApiClient>().postJson(
        '/auth/refresh',
        {'refresh_token': refreshToken},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['access_token'] != null) {
          await _storage.write(key: 'access_token', value: data['access_token']);
        }
        if (data['refresh_token'] != null) {
          await _storage.write(key: 'refresh_token', value: data['refresh_token']);
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────

  /// Revokes the refresh token server-side, then wipes all local session data.
  ///
  /// The server call is best-effort — local tokens are always cleared even if
  /// the network request fails.
  Future<void> logout() async {
    try {
      final refreshToken = await _storage.read(key: 'refresh_token');
      final accessToken = await _storage.read(key: 'access_token');
      if (refreshToken != null && accessToken != null) {
        await locator<ApiClient>().postJson(
          '/auth/logout',
          {'refresh_token': refreshToken},
          token: accessToken,
        );
      }
    } catch (_) {
      // best-effort
    } finally {
      await _storage.delete(key: 'access_token');
      await _storage.delete(key: 'refresh_token');
    }
  }
}
