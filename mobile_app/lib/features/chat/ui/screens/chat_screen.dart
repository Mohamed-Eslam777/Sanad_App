import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_cubit.dart';
import 'package:mobile_app/features/chat/logic/cubit/chat_state.dart';
import 'package:mobile_app/features/chat/ui/widgets/chat_bubble.dart';
import 'package:mobile_app/features/chat/ui/widgets/chat_input_field.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';
import 'package:mobile_app/shared/models/user_model.dart';

/// Chat screen — real-time messaging with text and voice notes.
///
/// Delegates all network logic to [ChatCubit]. The screen is purely
/// a BlocConsumer that renders the message list and input bar.
/// Audio recording remains ephemeral UI state inside [ChatInputField].
class ChatScreen extends StatefulWidget {
  final int requestId;
  final UserModel currentUser;
  final UserModel otherUser;

  const ChatScreen({
    super.key,
    required this.requestId,
    required this.currentUser,
    required this.otherUser,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<ChatCubit, ChatState>(
      listener: (context, state) {
        if (state.status == ChatStatus.error &&
            state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!,
                  style: GoogleFonts.cairo()),
              backgroundColor: Colors.red[700],
              duration: const Duration(seconds: 5),
            ),
          );
          context.read<ChatCubit>().clearError();
        }

        // Auto-scroll on new messages
        if (state.status == ChatStatus.loaded &&
            state.allMessages.isNotEmpty) {
          _scrollToBottom();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white,
                  backgroundImage: widget.otherUser.selfiePath != null
                      ? NetworkImage(ApiConstants.getUploadedFileUrl(
                          widget.otherUser.selfiePath!))
                      : null,
                  child: widget.otherUser.selfiePath == null
                      ? Icon(Icons.person, color: cs.primary, size: 20)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.otherUser.name,
                          style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      Text(
                        widget.otherUser.role == 'volunteer'
                            ? l10n.volunteerRole
                            : l10n.needyRole,
                        style: GoogleFonts.cairo(
                            fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              // ── Offline Indicator ───────────────────────────────────
              if (state.wsStatus == WebSocketConnectionStatus.disconnected)
                Container(
                  width: double.infinity,
                  color: Colors.amber[800],
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'غير متصل. ستتم مزامنة الرسائل عند عودة الاتصال.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              // ── Message list ────────────────────────────────────────
              Expanded(
                child: state.status == ChatStatus.loading &&
                        state.allMessages.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.allMessages.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.chat_bubble_outline,
                                    size: 60,
                                    color: cs.onSurface
                                        .withValues(alpha: 0.3)),
                                const SizedBox(height: 16),
                                Text(l10n.noMessagesYet,
                                    style: GoogleFonts.cairo(
                                        fontSize: 16,
                                        color: cs.onSurface
                                            .withValues(alpha: 0.5))),
                                const SizedBox(height: 8),
                                Text(l10n.startConversation,
                                    style: GoogleFonts.cairo(
                                        fontSize: 14,
                                        color: cs.onSurface
                                            .withValues(alpha: 0.4))),
                              ],
                            ),
                          )
                        : ListView.builder(
                            key: const ValueKey('messages_list'),
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: state.allMessages.length,
                            itemBuilder: (_, i) => ChatBubble(
                              message: state.allMessages[i],
                              currentUserId: widget.currentUser.id,
                              otherUserSelfiePath:
                                  widget.otherUser.selfiePath,
                            ),
                          ),
              ),

              // ── Typing Indicator ───────────────────────────────────
              if (state.isOtherUserTyping)
                Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text(
                    '${widget.otherUser.name} يكتب...',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),

              // ── Input bar ──────────────────────────────────────────
              ChatInputField(
                isSending: state.status == ChatStatus.sending,
                onSendText: (text) =>
                    context.read<ChatCubit>().sendTextMessage(text),
                onSendAudio: (path) =>
                    context.read<ChatCubit>().sendAudioMessage(path),
              ),
            ],
          ),
        );
      },
    );
  }
}
