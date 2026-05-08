import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile_app/features/chat/data/repositories/chat_repository.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_state.dart';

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

  ChatCubit({
    required ChatRepository repository,
    required this.requestId,
    required this.currentUserId,
    required this.otherUserId,
  })  : _repository = repository,
        super(const ChatState()) {
    // Start loading + polling immediately on creation
    fetchMessages();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => fetchMessages(silent: true),
    );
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
    return super.close();
  }
}
