import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_state.dart';
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/chat/data/models/chat_message.dart';

/// Manages chat business logic — message polling, sending text/audio.
///
/// Listens to the global [WebSocketService] singleton (notification channel)
/// for `new_chat_message`, `typing`, and `message_read` events that are
/// scoped to this [requestId]. The backend pushes these over the same
/// `/ws/notifications/{userId}` channel — there is no separate chat WS.
class ChatCubit extends Cubit<ChatState> {
  final ChatRepository _repository;
  final int requestId;
  final int currentUserId;
  final int otherUserId;

  Timer? _pollingTimer;

  // Capture the singleton once so all references are to the same instance.
  final WebSocketService _webSocketService = WebSocketService();
  StreamSubscription? _wsStatusSubscription;
  StreamSubscription? _wsMessageSubscription;
  Timer? _typingTimer;

  final List<String> _pendingTextMessages = [];
  final List<String> _pendingAudioMessages = [];

  ChatCubit({
    required ChatRepository repository,
    required this.requestId,
    required this.currentUserId,
    required this.otherUserId,
  })  : _repository = repository,
        // ── FIX: seed initial state from the live singleton status ─────────
        // If WebSocketService was connected before this cubit was created the
        // statusStream will NOT re-emit, so we must read .status directly.
        super(ChatState(wsStatus: WebSocketService().status)) {
    debugPrint(
      '💬 ChatCubit init — requestId: $requestId, '
      'currentUser: $currentUserId, otherUser: $otherUserId',
    );
    debugPrint(
      '🔌 Chat is using notification WS — '
      '${ApiConstants.getWebSocketUrl(currentUserId)} '
      '(initial status: ${WebSocketService().status.name})',
    );

    fetchMessages();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => fetchMessages(silent: true),
    );

    _wsStatusSubscription = _webSocketService.statusStream.listen((status) {
      debugPrint('🔌 Chat WS status → ${status.name}');
      if (status == WebSocketConnectionStatus.connected) {
        _flushPendingQueue();
      }
      emit(state.copyWith(wsStatus: status));
    });

    _wsMessageSubscription = _webSocketService.messageStream.listen(_onWsMessage);

    // ── FIX: if already connected, flush any pre-queued messages now ───
    if (_webSocketService.isConnected) {
      _flushPendingQueue();
    }
  }

  void _onWsMessage(Map<String, dynamic> data) {
    final type = data['type'];
    if (type == 'new_chat_message') {
      final msgData = data['data'];
      if (msgData != null && (msgData['request_id'] == requestId || msgData['sender_id'] == otherUserId)) {
        fetchMessages(silent: true);
      }
    } else if (type == 'typing') {
      final msgData = data['data'];
      if (msgData != null && msgData['sender_id'] == otherUserId) {
        emit(state.copyWith(isOtherUserTyping: true));
        _typingTimer?.cancel();
        _typingTimer = Timer(const Duration(seconds: 3), () {
          if (!isClosed) emit(state.copyWith(isOtherUserTyping: false));
        });
      }
    } else if (type == 'message_read') {
      final msgData = data['data'];
      if (msgData != null && msgData['reader_id'] == otherUserId) {
        fetchMessages(silent: true);
      }
    }
  }

  // ── Flush queue ───────────────────────────────────────────────────────
  Future<void> _flushPendingQueue() async {
    if (_pendingTextMessages.isEmpty && _pendingAudioMessages.isEmpty) return;
    
    final textsToSend = List<String>.from(_pendingTextMessages);
    final audiosToSend = List<String>.from(_pendingAudioMessages);
    
    _pendingTextMessages.clear();
    _pendingAudioMessages.clear();

    _updatePendingMessagesState();

    for (final text in textsToSend) {
      await sendTextMessage(text);
    }
    for (final audio in audiosToSend) {
      await sendAudioMessage(audio);
    }
  }

  void _updatePendingMessagesState() {
    final List<ChatMessage> mockPending = [];
    final now = DateTime.now().toIso8601String();
    
    int tempId = -1;
    for (final text in _pendingTextMessages) {
      mockPending.add(ChatMessage(
        id: tempId--,
        senderId: currentUserId,
        senderName: '',
        receiverId: otherUserId,
        message: text,
        timestamp: now,
        isRead: false,
        isPending: true,
      ));
    }
    
    for (final audio in _pendingAudioMessages) {
      mockPending.add(ChatMessage(
        id: tempId--,
        senderId: currentUserId,
        senderName: '',
        receiverId: otherUserId,
        message: 'رسالة صوتية',
        audioUrl: audio,
        timestamp: now,
        isRead: false,
        isPending: true,
      ));
    }

    emit(state.copyWith(pendingMessages: mockPending));
  }

  // ── Fetch messages ────────────────────────────────────────────────────

  /// Fetches the full message history.
  ///
  /// When [silent] is true (polling refresh), errors and loading
  /// indicators are suppressed to avoid flickering.
  Future<void> fetchMessages({bool silent = false}) async {
    if (!silent && state.status != ChatStatus.sending) {
      emit(state.copyWith(status: ChatStatus.loading));
    }

    final result = await _repository.fetchMessages(
      requestId: requestId,
    );

    if (isClosed) return;

    if (result.isSuccess) {
      emit(state.copyWith(
        status: ChatStatus.loaded,
        messages: result.data ?? [],
      ));
    } else if (!silent) {
      emit(state.copyWith(
        status: ChatStatus.error,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Send text message ─────────────────────────────────────────────────

  /// Sends a text message.
  Future<void> sendTextMessage(String text) async {
    if (text.trim().isEmpty) return;

    if (!_webSocketService.isConnected) {
      debugPrint('⚠️ Chat WS not connected — queuing text message');
      _pendingTextMessages.add(text.trim());
      _updatePendingMessagesState();
      return;
    }

    emit(state.copyWith(status: ChatStatus.sending));

    final result = await _repository.sendMessage(
      requestId: requestId,
      receiverId: otherUserId,
      text: text.trim(),
    );

    if (isClosed) return;

    if (result.isSuccess) {
      await fetchMessages(silent: true);
    } else {
      emit(state.copyWith(
        status: ChatStatus.error,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Send audio message ────────────────────────────────────────────────

  /// Sends an audio message from the given file path (or blob URL on web).
  Future<void> sendAudioMessage(String audioFilePath) async {
    if (audioFilePath.isEmpty) return;

    if (!_webSocketService.isConnected) {
      debugPrint('⚠️ Chat WS not connected — queuing audio message');
      _pendingAudioMessages.add(audioFilePath);
      _updatePendingMessagesState();
      return;
    }

    emit(state.copyWith(status: ChatStatus.sending));

    final result = await _repository.sendMessage(
      requestId: requestId,
      receiverId: otherUserId,
      audioFilePath: audioFilePath,
    );

    if (isClosed) return;

    if (result.isSuccess) {
      await fetchMessages(silent: true);
    } else {
      emit(state.copyWith(
        status: ChatStatus.error,
        errorMessage: result.errorMessage,
      ));
    }
  }

  /// Clears the error and returns to loaded state.
  void clearError() {
    emit(state.copyWith(status: ChatStatus.loaded));
  }

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    _typingTimer?.cancel();
    _wsStatusSubscription?.cancel();
    _wsMessageSubscription?.cancel();
    return super.close();
  }
}
