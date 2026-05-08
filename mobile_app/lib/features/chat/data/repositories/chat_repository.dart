import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/config/app_config.dart';
import 'package:mobile_app/core/utils/file_utils.dart';
import 'package:mobile_app/features/chat/data/models/chat_message.dart';

/// Generic result wrapper for chat operations.
class ChatResult<T> {
  final T? data;
  final String? errorMessage;

  const ChatResult._({this.data, this.errorMessage});

  factory ChatResult.success([T? data]) => ChatResult._(data: data);
  factory ChatResult.failure(String message) =>
      ChatResult._(errorMessage: message);

  bool get isSuccess => errorMessage == null;
}

/// Single source of truth for all chat-related network operations.
///
/// Consumed by [ChatCubit]. No [BuildContext] dependency.
class ChatRepository {
  // ── Fetch message history ─────────────────────────────────────────────

  /// Retrieves the full chat history for a given [requestId] and [userId].
  Future<ChatResult<List<ChatMessage>>> fetchMessages({
    required int requestId,
    required int userId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.chatHistoryUrl(requestId, userId)),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data =
            json.decode(utf8.decode(response.bodyBytes));
        final messages = data.map((j) => ChatMessage.fromJson(j)).toList();
        return ChatResult.success(messages);
      }

      return ChatResult.failure('fetch_failed');
    } catch (_) {
      return ChatResult.failure('connection_error');
    }
  }

  // ── Upload audio file ─────────────────────────────────────────────────

  /// Uploads an audio file (blob URL on web, file path on native).
  ///
  /// Returns the server-assigned audio URL on success.
  Future<ChatResult<String>> uploadAudio({
    required String audioFilePath,
    required int senderId,
  }) async {
    try {
      final uploadReq = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.uploadAudioUrl),
      )
        ..headers['X-Admin-Secret'] = AppConfig.adminSecret
        ..fields['sender_id'] = senderId.toString();

      if (kIsWeb) {
        final blobRes = await http.get(Uri.parse(audioFilePath));
        if (blobRes.statusCode != 200) {
          return ChatResult.failure('error_reading_audio');
        }
        uploadReq.files.add(http.MultipartFile.fromBytes(
          'file',
          blobRes.bodyBytes,
          filename: 'voice_${DateTime.now().millisecondsSinceEpoch}.opus',
        ));
      } else {
        uploadReq.files
            .add(await http.MultipartFile.fromPath('file', audioFilePath));
      }

      debugPrint('🎙️ Starting Audio Upload Request...');
      final uploadRes = await uploadReq.send();
      final uploadBody = await uploadRes.stream.bytesToString();
      debugPrint('🎙️ Upload Response Code: ${uploadRes.statusCode}');
      debugPrint('🎙️ Upload Response Body: $uploadBody');

      if (uploadRes.statusCode != 200) {
        String detail = uploadBody;
        try {
          detail = json.decode(uploadBody)['detail'] ?? uploadBody;
        } catch (_) {}
        return ChatResult.failure('error_uploading_audio: $detail');
      }

      final audioUrl = json.decode(uploadBody)['audio_url'] as String?;
      if (audioUrl == null || audioUrl.isEmpty) {
        return ChatResult.failure('no_audio_url');
      }

      return ChatResult.success(audioUrl);
    } catch (e) {
      return ChatResult.failure('upload_error: $e');
    }
  }

  // ── Send message ──────────────────────────────────────────────────────

  /// Sends a chat message (text, audio, or both).
  ///
  /// If [audioFilePath] is provided, the audio is uploaded first, then
  /// the message is sent with the resulting URL. Cleans up temp files
  /// on native after completion.
  Future<ChatResult<void>> sendMessage({
    required int requestId,
    required int senderId,
    required int receiverId,
    String text = '',
    String? audioFilePath,
  }) async {
    if (text.isEmpty && audioFilePath == null) {
      return ChatResult.failure('empty_message');
    }

    try {
      String? audioUrl;

      // Step 1: upload audio if present
      if (audioFilePath != null && audioFilePath.isNotEmpty) {
        final uploadResult = await uploadAudio(
          audioFilePath: audioFilePath,
          senderId: senderId,
        );

        if (!uploadResult.isSuccess) {
          return ChatResult.failure(
              uploadResult.errorMessage ?? 'upload_failed');
        }
        audioUrl = uploadResult.data;
      }

      // Step 2: send the chat message
      final msgReq = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.sendMessageUrl),
      )
        ..headers['X-Admin-Secret'] = AppConfig.adminSecret
        ..fields['request_id'] = requestId.toString()
        ..fields['sender_id'] = senderId.toString()
        ..fields['receiver_id'] = receiverId.toString()
        ..fields['message'] = text;

      if (audioUrl != null) {
        msgReq.fields['audio_url'] = audioUrl;
      }

      final msgRes = await msgReq.send();
      final msgBody = await msgRes.stream.bytesToString();

      if (msgRes.statusCode != 200) {
        String detail = msgBody;
        try {
          detail = json.decode(msgBody)['detail'] ?? msgBody;
        } catch (_) {}
        return ChatResult.failure('send_failed: $detail');
      }

      return ChatResult.success();
    } catch (e) {
      return ChatResult.failure('connection_error: $e');
    } finally {
      // Clean up native temp file
      if (!kIsWeb && audioFilePath != null && audioFilePath.isNotEmpty) {
        await deleteFile(audioFilePath);
      }
    }
  }
}
