/// Chat message data model.
///
/// Maps directly to the JSON returned by the chat history endpoint
/// and the send-message response.
class ChatMessage {
  final int id;
  final int senderId;
  final String senderName;
  final int receiverId;
  final String message;
  final String? audioUrl;
  final String timestamp;
  final bool isRead;
  final bool isPending;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.message,
    this.audioUrl,
    required this.timestamp,
    required this.isRead,
    this.isPending = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] ?? 0,
        senderId: json['sender_id'] ?? 0,
        senderName: json['sender_name'] ?? '',
        receiverId: json['receiver_id'] ?? 0,
        message: json['message'] ?? '',
        audioUrl: json['audio_url'] as String?,
        timestamp: json['timestamp'] ?? '',
        isRead: json['is_read'] ?? false,
        isPending: false,
      );
}
