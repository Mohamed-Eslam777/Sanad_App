import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/api_service.dart';

/// Top-level FCM background handler — must be a top-level function.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('🔔 Background FCM: ${message.notification?.title}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_initialized) return;

    // ── Firebase & FCM setup ─────────────────────────────────────────────
    try {
      await Firebase.initializeApp();

      // Register the top-level background handler
      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      // Retrieve (or create) the FCM device token and send it to backend
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null) {
        debugPrint('🔑 FCM token: ${fcmToken.substring(0, 20)}...');
        await _saveFcmTokenToBackend(fcmToken);
      }

      // Re-register whenever the token is rotated
      FirebaseMessaging.instance.onTokenRefresh
          .listen(_saveFcmTokenToBackend);

      debugPrint('✅ FCM initialized');
    } catch (e) {
      // Firebase may not be configured in all build flavors (e.g. web dev).
      // Local notifications still work without it.
      debugPrint('⚠️ FCM init skipped: $e');
    }

    // ── Local notification setup ─────────────────────────────────────────

    // Android initialization settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // Combined initialization settings
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Initialize
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permissions
    await _requestPermissions();

    _initialized = true;
    debugPrint('✅ Notification service initialized');
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    if (kIsWeb) return; // Skip on Web
    
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android 13+ requires notification permission
      final status = await Permission.notification.request();
      if (status.isGranted) {
        debugPrint('✅ Notification permission granted');
      } else {
        debugPrint('❌ Notification permission denied');
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS permissions
      await _notifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    
    if (response.payload != null) {
      final payload = response.payload!;
      if (payload.startsWith('new_request:')) {
        // Navigate to volunteer dashboard or request details
        debugPrint('Navigating to new request details');
      } else if (payload.startsWith('request_accepted:')) {
        // Navigate to individual dashboard
        debugPrint('Navigating to individual dashboard');
      } else if (payload.startsWith('volunteer_offered:')) {
        // Navigate to individual dashboard
        debugPrint('Navigating to individual dashboard');
      }
    }
  }

  /// Show a local notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'sanad_channel', // Channel ID
      'Sanad Notifications', // Channel name
      channelDescription: 'Notifications for Sanad help requests',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );

    debugPrint('📬 Notification shown: $title');
  }

  /// Show notification for new help request
  Future<void> showNewRequestNotification({
    required int requestId,
    required String requestType,
    required String location,
  }) async {
    await showNotification(
      id: requestId,
      title: '🆕 طلب مساعدة جديد',
      body: '$requestType في $location',
      payload: 'new_request:$requestId',
    );
  }

  /// Show notification for accepted request
  Future<void> showRequestAcceptedNotification({
    required int requestId,
    required String individualName,
  }) async {
    await showNotification(
      id: requestId + 10000, // Offset to avoid ID collision
      title: '✅ تم قبول عرضك',
      body: 'قبل $individualName عرضك للمساعدة',
      payload: 'request_accepted:$requestId',
    );
  }

  /// Show notification for volunteer offer
  Future<void> showVolunteerOfferedNotification({
    required int requestId,
    required String volunteerName,
  }) async {
    await showNotification(
      id: requestId + 20000, // Offset to avoid ID collision
      title: '👋 متطوع جديد',
      body: 'تقدم $volunteerName لمساعدتك',
      payload: 'volunteer_offered:$requestId',
    );
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // ── FCM helpers ──────────────────────────────────────────────────────

  /// Send the FCM device token to the backend so it can deliver push
  /// notifications even when the app is closed.
  Future<void> _saveFcmTokenToBackend(String token) async {
    try {
      final response = await ApiClient().post(
        Uri.parse('${ApiConstants.baseUrl}/users/me/fcm-token'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'fcm_token': token}),
      );
      if (response.statusCode == 200) {
        debugPrint('✅ FCM token saved to backend');
      } else {
        debugPrint('⚠️ FCM token save failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Failed to save FCM token: $e');
    }
  }
}