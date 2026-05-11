import 'package:equatable/equatable.dart';

import 'package:mobile_app/features/chat/data/models/chat_message.dart';
import 'package:mobile_app/core/services/websocket_service.dart';

/// Status of the chat session.
enum ChatStatus {
  loading,
  loaded,
  sending,
  error,
}

/// Immutable state for [ChatCubit].
class ChatState extends Equatable {
  final ChatStatus status;
  final List<ChatMessage> messages;
  final List<ChatMessage> pendingMessages;
  final String? errorMessage;
  final WebSocketConnectionStatus wsStatus;

  const ChatState({
    this.status = ChatStatus.loading,
    this.messages = const [],
    this.pendingMessages = const [],
    this.errorMessage,
    this.wsStatus = WebSocketConnectionStatus.disconnected,
  });

  ChatState copyWith({
    ChatStatus? status,
    List<ChatMessage>? messages,
    List<ChatMessage>? pendingMessages,
    String? errorMessage,
    WebSocketConnectionStatus? wsStatus,
  }) {
    return ChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      pendingMessages: pendingMessages ?? this.pendingMessages,
      errorMessage: errorMessage,
      wsStatus: wsStatus ?? this.wsStatus,
    );
  }

  List<ChatMessage> get allMessages {
    return [...messages, ...pendingMessages];
  }

  @override
  List<Object?> get props => [status, messages, pendingMessages, errorMessage, wsStatus];
}
