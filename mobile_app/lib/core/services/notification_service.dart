import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;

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
}