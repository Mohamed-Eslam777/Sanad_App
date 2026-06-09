import 'package:mobile_app/core/config/app_config.dart';

/// API endpoint constants
class ApiConstants {
  // Private constructor to prevent instantiation
  ApiConstants._();

  /// Base URL for all API calls
  static String get baseUrl => AppConfig.apiBaseUrl;
  
  /// Health check / Docs URL
  static String get healthCheckUrl => '$baseUrl/docs';

  /// Headers required for all /admin/ requests
  static Map<String, String> get adminHeaders => {
    'X-Admin-Secret': AppConfig.adminSecret,
  };

  /// Authentication endpoints
  static String get loginUrl => '$baseUrl/login/';
  static String get registerUrl => '$baseUrl/register/';
  static String get forgotPasswordUrl => '$baseUrl/auth/forgot-password';
  static String get verifyOtpUrl => '$baseUrl/auth/verify-otp';
  static String get resetPasswordUrl => '$baseUrl/auth/reset-password';

  /// Admin endpoints
  static String get adminUsersUrl => '$baseUrl/admin/users';
  static String adminUserDetailsUrl(int userId) => '$baseUrl/admin/users/$userId';
  static String get adminVolunteersWithRatingsUrl => '$baseUrl/admin/volunteers-with-ratings';
  static String get adminIndividualsUrl => '$baseUrl/admin/individuals';
  static String get adminStatisticsUrl => '$baseUrl/admin/statistics';
  static String toggleUserStatusUrl(int userId) => '$baseUrl/admin/toggle-user-status/$userId';
  static String deleteUserUrl(int userId) => '$baseUrl/users/$userId';
  static String verifyVolunteerUrl(int userId) => '$baseUrl/admin/volunteers/$userId/verify';

  /// User Profile endpoints
  static String get userProfileUrl => '$baseUrl/users/me';
  static String updateUserProfileUrl(int userId) => '$baseUrl/users/me/$userId';
  static String volunteerProfileUrl(int userId) => '$baseUrl/users/$userId/profile';
  static String publicProfileUrl(int userId) => '$baseUrl/users/$userId/public_profile';

  /// Help Request endpoints
  static String get createHelpRequestUrl => '$baseUrl/help-requests/';
  static String get activeRequestsUrl => '$baseUrl/help-requests/active';
  static String get myRequestsUrl => '$baseUrl/help-requests/my-requests';
  static String get myAcceptedRequestsUrl => '$baseUrl/help-requests/my-accepted';
  static String acceptRequestUrl(int requestId) => '$baseUrl/help-requests/$requestId/accept';
  static String cancelRequestUrl(int requestId) => '$baseUrl/help-requests/$requestId/cancel';
  static String respondToVolunteerUrl(int requestId) => '$baseUrl/help-requests/$requestId/individual-response';
  static String completeRequestUrl(int requestId) => '$baseUrl/help-requests/$requestId/complete';

  /// Chat endpoints
  static String get sendMessageUrl => '$baseUrl/chat/send';
  static String get uploadAudioUrl => '$baseUrl/chat/upload-audio';
  static String chatHistoryUrl(int requestId) => '$baseUrl/chat/history/$requestId';
  static String markMessageReadUrl(int messageId) => '$baseUrl/chat/mark-read/$messageId';

  /// Rating endpoints
  static String get createRatingUrl => '$baseUrl/ratings/';
  static String get volunteerRatingsUrl => '$baseUrl/ratings/volunteer';
  static String volunteerStatsUrl(int volunteerId) => '$baseUrl/volunteer/stats/$volunteerId';
  static String checkRatingUrl(int requestId) => '$baseUrl/ratings/check/$requestId';
  static String deleteReviewUrl(int reviewId) => '$baseUrl/admin/reviews/$reviewId';

  /// Report endpoints
  static String get reportsUrl => '$baseUrl/reports/';
  static String reportDetailUrl(int reportId) => '$baseUrl/reports/$reportId';
  static String reportResolveUrl(int reportId) => '$baseUrl/reports/$reportId/resolve';
  static String reportDismissUrl(int reportId) => '$baseUrl/reports/$reportId/dismiss';


  /// File upload base URL
  static String get uploadsUrl => '$baseUrl/uploads';

  /// Build full URL for uploaded file
  static String getUploadedFileUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    return '$baseUrl/$path';
  }

  /// WebSocket URL for real-time notifications
  static String getWebSocketUrl(int volunteerId) {
    // Convert HTTP URL to WebSocket URL
    final wsBaseUrl = baseUrl.replaceFirst('http://', 'ws://').replaceFirst('https://', 'wss://');
    return '$wsBaseUrl/ws/notifications/$volunteerId';
  }
}