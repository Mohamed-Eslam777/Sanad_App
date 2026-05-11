import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_state.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/chat/data/models/chat_message.dart';

/// Manages chat business logic — message polling, sending text/audio.
///
/// Owns a 3-second polling timer to refresh messages. The UI remains
/// responsible for ephemeral audio recording state.
class ChatCubit extends Cubit<ChatState> {
  final ChatRepository _repository;
  final int requestId;
  final int currentUserId;
  final int otherUserId;

  Timer? _pollingTimer;
  
  final WebSocketService _webSocketService = WebSocketService();
  StreamSubscription? _wsStatusSubscription;

  final List<String> _pendingTextMessages = [];
  final List<String> _pendingAudioMessages = [];

  ChatCubit({
    required ChatRepository repository,
    required this.requestId,
    required this.currentUserId,
    required this.otherUserId,
  })  : _repository = repository,
        super(ChatState(wsStatus: WebSocketService().status)) {
    fetchMessages();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => fetchMessages(silent: true),
    );

    _wsStatusSubscription = _webSocketService.statusStream.listen((status) {
      if (status == WebSocketConnectionStatus.connected) {
        _flushPendingQueue();
      }
      emit(state.copyWith(wsStatus: status));
    });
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
      userId: currentUserId,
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

    if (_webSocketService.status != WebSocketConnectionStatus.connected) {
      _pendingTextMessages.add(text.trim());
      _updatePendingMessagesState();
      return;
    }

    emit(state.copyWith(status: ChatStatus.sending));

    final result = await _repository.sendMessage(
      requestId: requestId,
      senderId: currentUserId,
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

    if (_webSocketService.status != WebSocketConnectionStatus.connected) {
      _pendingAudioMessages.add(audioFilePath);
      _updatePendingMessagesState();
      return;
    }

    emit(state.copyWith(status: ChatStatus.sending));

    final result = await _repository.sendMessage(
      requestId: requestId,
      senderId: currentUserId,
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
    _wsStatusSubscription?.cancel();
    return super.close();
  }
}
