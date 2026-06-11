import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/notification_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum WebSocketConnectionStatus { connected, connecting, disconnected }

class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  static const _storage = FlutterSecureStorage();

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  
  int? _volunteerId;
  final _statusController = StreamController<WebSocketConnectionStatus>.broadcast();
  
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;
  
  WebSocketConnectionStatus _status = WebSocketConnectionStatus.disconnected;
  WebSocketConnectionStatus get status => _status;
  Stream<WebSocketConnectionStatus> get statusStream => _statusController.stream;

  bool _shouldReconnect = true;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _heartbeatInterval = Duration(seconds: 15);

  final NotificationService _notificationService = NotificationService();
  
  // Callbacks
  Function(Map<String, dynamic>)? onMessageReceived;
  Function()? onConnected;
  Function()? onDisconnected;
  Function(String)? onError;

  bool get isConnected => _status == WebSocketConnectionStatus.connected;

  void _updateStatus(WebSocketConnectionStatus newStatus) {
    if (_status != newStatus) {
      _status = newStatus;
      _statusController.add(_status);
    }
  }

  /// Connect to WebSocket server
  Future<void> connect(int volunteerId) async {
    if (isConnected && _volunteerId == volunteerId) {
      debugPrint('⚠️ Already connected to WebSocket');
      return;
    }

    _volunteerId = volunteerId;
    _shouldReconnect = true;
    _reconnectAttempts = 0;

    await _connectInternal();
  }

  Future<void> _connectInternal() async {
    try {
      _updateStatus(WebSocketConnectionStatus.connecting);
      
      // Close existing connection if any
      await disconnect(shouldReconnect: false);

      // Get token BEFORE connecting — must be sent as first message
      final token = await _storage.read(key: 'access_token');

      // Build URL without token (token is sent as first message per Bug #54 fix)
      final wsUrl = ApiConstants.getWebSocketUrl(_volunteerId!);
      debugPrint('🔌 Connecting to WebSocket: $wsUrl');

      // Create WebSocket channel
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      // ── Bug fix: await handshake before writing ───────────────────────────
      // On Android physical devices WebSocketChannel.connect() returns before
      // the TCP/TLS+WS handshake completes. Writing to sink.add() before
      // awaiting _channel.ready means the token frame may be sent before the
      // server's receiver is active, which causes a JWTError on the backend
      // and a 1008 Policy Violation close. Awaiting `ready` ensures the full
      // handshake is done before we write the auth token as the first frame.
      try {
        await _channel!.ready;
      } catch (e) {
        // Handshake failed (e.g. server unreachable, TLS error).
        // Route through the normal error path so reconnect logic applies.
        debugPrint('❌ WebSocket handshake failed: $e');
        _updateStatus(WebSocketConnectionStatus.disconnected);
        onError?.call(e.toString());
        _scheduleReconnect();
        return;
      }

      // Send JWT as FIRST message immediately after handshake is complete.
      // The backend expects a raw JWT token (no 'Bearer ' prefix) as the
      // very first text frame within 10 seconds of accepting the connection.
      if (token != null && token.isNotEmpty) {
        _channel!.sink.add(token);
        debugPrint('🔑 Auth token sent as first message (post-handshake)');
      } else {
        debugPrint('⚠️ No access_token found — server may reject connection');
      }

      // Listen to messages
      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onStreamError,
        onDone: _onStreamDone,
      );

      _reconnectAttempts = 0;
      _updateStatus(WebSocketConnectionStatus.connected);
      debugPrint('✅ WebSocket connected');

      // Start heartbeat
      _startHeartbeat();

      // Notify callback
      onConnected?.call();
    } catch (e) {
      debugPrint('❌ WebSocket connection error: $e');
      _updateStatus(WebSocketConnectionStatus.disconnected);
      onError?.call(e.toString());
      
      // Attempt reconnection
      _scheduleReconnect();
    }
  }

  /// Handle incoming messages
  void _onMessage(dynamic message) {
    // ── Guard: non-JSON frames (e.g. raw "pong" string) ────────────────
    final Map<String, dynamic> data;
    try {
      data = json.decode(message) as Map<String, dynamic>;
    } on FormatException {
      // Raw string frame — silently ignore
      return;
    }

    final type = data['type'] ?? data['event'];
    debugPrint('📨 WebSocket message received: $type');

    // Handle different message types
    switch (type) {
      case 'connection_established':
        debugPrint('✅ Connection established: ${data['message']}');
        break;

      case 'pong':
        // Heartbeat response — no action needed
        break;

      case 'new_help_request':
        _handleNewHelpRequest(data);
        break;

      case 'request_accepted':
        _handleRequestAccepted(data);
        break;

      case 'volunteer_offered':
        _handleVolunteerOffered(data);
        break;

      case 'new_chat_message':
        debugPrint('💬 New chat message received');
        break;

      case 'typing':
        debugPrint('✍️ User is typing...');
        break;

      case 'message_read':
        debugPrint('👀 Message read receipt received');
        break;

      default:
        debugPrint('⚠️ Unknown message type: $type');
    }

    // Notify callback
    onMessageReceived?.call(data);
    _messageController.add(data);
  }

  /// Handle new help request notification
  void _handleNewHelpRequest(Map<String, dynamic> data) {
    final requestData = data['data'] as Map<String, dynamic>;
    
    _notificationService.showNewRequestNotification(
      requestId: requestData['id'],
      requestType: requestData['request_type'] ?? 'مساعدة',
      location: requestData['location'] ?? 'غير محدد',
    );
  }

  /// Handle request accepted notification
  void _handleRequestAccepted(Map<String, dynamic> data) {
    final requestData = data['data'] as Map<String, dynamic>;
    
    _notificationService.showRequestAcceptedNotification(
      requestId: data['request_id'],
      individualName: requestData['individual_name'] ?? 'الشخص المحتاج',
    );
  }

  /// Handle volunteer offered notification
  void _handleVolunteerOffered(Map<String, dynamic> data) {
    final requestData = data['data']['request'] as Map<String, dynamic>;
    final volunteerData = data['data']['volunteer'] as Map<String, dynamic>;
    
    _notificationService.showVolunteerOfferedNotification(
      requestId: requestData['id'],
      volunteerName: volunteerData['name'] ?? 'متطوع',
    );
  }

  /// Handle stream errors
  void _onStreamError(Object error) {
    debugPrint('❌ WebSocket stream error: $error');
    _updateStatus(WebSocketConnectionStatus.disconnected);
    onError?.call(error.toString());
    _scheduleReconnect();
  }

  /// Handle stream done (connection closed)
  void _onStreamDone() {
    final closeCode = _channel?.closeCode;
    final closeReason = _channel?.closeReason ?? '';
    debugPrint('🔌 WebSocket connection closed — code: $closeCode, reason: $closeReason');

    // Auth failure: backend rejects the token with close code 4001 (custom)
    // or 1008 (WS_1008_POLICY_VIOLATION — standard RFC 6455 policy violation,
    // also used by the backend when JWT user_id doesn't match the URL param).
    // Do NOT reconnect on auth errors — the token won't become valid by itself
    // and reconnect loops would hammer the server with rejected connections.
    if (closeCode == 4001 || closeCode == 1008) {
      debugPrint('🚫 WebSocket auth rejected (code $closeCode): $closeReason');
      _shouldReconnect = false;
      onError?.call('WebSocket authentication failed — please log in again.');
      _updateStatus(WebSocketConnectionStatus.disconnected);
      _stopHeartbeat();
      onDisconnected?.call();
      return;
    }

    // Server-side error (1011 = keepalive ping timeout or internal server error).
    // This is a transient failure — always reconnect, and reset the attempt
    // counter so a full backoff budget is available for the fresh session.
    if (closeCode == 1011) {
      debugPrint('⚠️ WebSocket closed with 1011 (server error / ping timeout) — will reconnect');
      _reconnectAttempts = 0;
    }

    _updateStatus(WebSocketConnectionStatus.disconnected);
    _stopHeartbeat();
    onDisconnected?.call();
    
    if (_shouldReconnect) {
      _scheduleReconnect();
    }
  }

  /// Start heartbeat to keep connection alive
  void _startHeartbeat() {
    _stopHeartbeat();
    
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (timer) {
      if (isConnected && _channel != null) {
        try {
          _channel!.sink.add('ping');
          debugPrint('💓 Heartbeat sent');
        } catch (e) {
          debugPrint('❌ Heartbeat failed: $e');
          _scheduleReconnect();
        }
      }
    });
  }

  /// Stop heartbeat timer
  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// Schedule reconnection attempt
  void _scheduleReconnect() {
    if (!_shouldReconnect || _volunteerId == null) return;

    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('❌ Max reconnection attempts reached');
      onError?.call('فشل الاتصال بعد عدة محاولات');
      return;
    }

    _reconnectAttempts++;
    final delaySeconds = math.pow(2, _reconnectAttempts - 1).toInt();
    final delay = Duration(seconds: delaySeconds);
    
    debugPrint('🔄 Scheduling reconnect attempt $_reconnectAttempts/$_maxReconnectAttempts in ${delay.inSeconds}s');

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      debugPrint('🔄 Attempting to reconnect...');
      _connectInternal();
    });
  }

  /// Send a message through WebSocket
  void sendMessage(String message) {
    if (isConnected && _channel != null) {
      try {
        _channel!.sink.add(message);
        debugPrint('📤 Message sent: $message');
      } catch (e) {
        debugPrint('❌ Failed to send message: $e');
      }
    } else {
      debugPrint('⚠️ Cannot send message: Not connected');
    }
  }

  /// Disconnect from WebSocket
  Future<void> disconnect({bool shouldReconnect = false}) async {
    debugPrint('🔌 Disconnecting WebSocket...');
    
    _shouldReconnect = shouldReconnect;
    _updateStatus(WebSocketConnectionStatus.disconnected);
    
    _stopHeartbeat();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    
    await _subscription?.cancel();
    _subscription = null;
    
    try {
      await _channel?.sink.close(1000);
    } catch (e) {
      debugPrint('⚠️ WebSocket close error (ignored): $e');
    }
    _channel = null;
    
    debugPrint('✅ WebSocket disconnected');
  }

  /// Reconnect to WebSocket
  Future<void> reconnect() async {
    if (_volunteerId != null) {
      await connect(_volunteerId!);
    }
  }

  /// Dispose resources
  void dispose() {
    disconnect(shouldReconnect: false);
  }
}