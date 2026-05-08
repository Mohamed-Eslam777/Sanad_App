import 'package:equatable/equatable.dart';

import 'package:mobile_app/features/chat/data/models/chat_message.dart';

/// Status of the chat session.
enum ChatStatus {
  /// Initial loading — fetching message history for the first time.
  loading,

  /// Messages loaded — [ChatState.messages] is populated.
  loaded,

  /// A send/upload operation is in progress.
  sending,

  /// An error occurred — [ChatState.errorMessage] has the detail.
  error,
}

/// Immutable state for [ChatCubit].
class ChatState extends Equatable {
  final ChatStatus status;
  final List<ChatMessage> messages;
  final String? errorMessage;

  const ChatState({
    this.status = ChatStatus.loading,
    this.messages = const [],
    this.errorMessage,
  });

  ChatState copyWith({
    ChatStatus? status,
    List<ChatMessage>? messages,
    String? errorMessage,
  }) {
    return ChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, messages, errorMessage];
}
