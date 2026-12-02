import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../models/coaching_room.dart';
import '../../models/room_message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';

class RoomChatScreen extends StatefulWidget {
  final String roomId;

  const RoomChatScreen({super.key, required this.roomId});

  @override
  State<RoomChatScreen> createState() => _RoomChatScreenState();
}

class _RoomChatScreenState extends State<RoomChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  int _lastKnownCount = 0;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (animated) {
        _scrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(maxExtent);
      }
    });
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _messageController.text).trim();
    if (text.isEmpty) return;

    if (preset == null) {
      _messageController.clear();
    }

    await context.read<CoachingProvider>().sendRoomMessage(
          roomId: widget.roomId,
          text: text,
        );
    _scrollToBottom();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDateDivider(DateTime dt) {
    final now = DateTime.now();
    if (_isSameDay(dt, now)) return 'Today';
    if (_isSameDay(dt, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    return DateFormat('MMM d, yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final coaching = context.watch<CoachingProvider>();
    final auth = context.watch<AuthProvider>();
    final isCoach = auth.isCoach;
    final currentUserId = auth.currentUser?.uid ?? '';
    final CoachingRoom? room = coaching.getRoom(widget.roomId);

    if (room == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF070E1A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF070E1A),
          foregroundColor: Colors.white,
          title: const Text('Room Chat'),
        ),
        body: const Center(
          child: Text(
            'Coaching room not found.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    final peerName = isCoach ? room.playerName : room.coachName;
    final peerAvatar = isCoach ? room.playerAvatarUrl : room.coachAvatarUrl;
    final messages = coaching.getMessagesForRoom(room.id);

    if (messages.length != _lastKnownCount) {
      final isInitialLoad = _lastKnownCount == 0;
      _lastKnownCount = messages.length;
      _scrollToBottom(animated: !isInitialLoad);
    }

    final quickReplies = isCoach
        ? const [
            'Great session today!',
            'Keep grip relaxed at the kitchen',
            'See you at our next session!',
          ]
        : const [
            'Confirming our next session!',
            'Working on my 3rd-shot drops today',
            'Quick question on footwork',
          ];

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C1726),
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 19, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Stack(
              children: [
                ProfileAvatar(
                  name: peerName,
                  imageUrl: peerAvatar,
                  radius: 19,
                ),
                if (room.isActive)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF0C1726),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${room.programName} · ${room.isActive ? 'Active' : 'Completed'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages Thread
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ProfileAvatar(
                            name: peerName,
                            imageUrl: peerAvatar,
                            radius: 34,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Chat with $peerName',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Coordinate session times, drill questions, and court tips for ${room.programName}.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderId == currentUserId ||
                          (isCoach && msg.senderRole == UserRole.coach) ||
                          (!isCoach && msg.senderRole == UserRole.player);

                      final showDateDivider = index == 0 ||
                          !_isSameDay(
                            messages[index - 1].createdAt,
                            msg.createdAt,
                          );
                      final isSameSenderAsPrev = !showDateDivider &&
                          messages[index - 1].senderId == msg.senderId;

                      return Column(
                        children: [
                          if (showDateDivider)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0E1A2E),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF1B2C42),
                                  ),
                                ),
                                child: Text(
                                  _formatDateDivider(msg.createdAt),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          _buildMessageBubble(
                            msg: msg,
                            isMe: isMe,
                            showSenderHeader: !isMe && !isSameSenderAsPrev,
                            peerAvatar: peerAvatar,
                          ),
                        ],
                      );
                    },
                  ),
          ),

          // Quick Reply Chips
          if (room.isActive)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: quickReplies.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  return ActionChip(
                    backgroundColor: const Color(0xFF0E1A2E),
                    side: const BorderSide(color: Color(0xFF1E3250)),
                    label: Text(
                      quickReplies[idx],
                      style: const TextStyle(
                        color: Color(0xFFC8D4E6),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _sendMessage(quickReplies[idx]),
                  );
                },
              ),
            ),

          // Messenger Composer Bar (or Read-only banner for archived rooms)
          if (!room.isActive)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF0C1726),
                border: Border(top: BorderSide(color: Color(0xFF1B2C42))),
              ),
              child: const Text(
                'This program is completed. Chat history is read-only.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF0C1726),
                  border: Border(top: BorderSide(color: Color(0xFF1B2C42))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF101E33),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFF1E3250)),
                        ),
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Message $peerName...',
                            hintStyle: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13.5,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.neonLimeCard,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: AppColors.deepNavy,
                          size: 20,
                        ),
                        tooltip: 'Send Message',
                        onPressed: () => _sendMessage(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble({
    required RoomMessage msg,
    required bool isMe,
    required bool showSenderHeader,
    required String? peerAvatar,
  }) {
    final timeStr = DateFormat('h:mm a').format(msg.createdAt);

    return Padding(
      padding: EdgeInsets.only(
        top: showSenderHeader ? 8 : 3,
        bottom: 3,
      ),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            SizedBox(
              width: 30,
              child: showSenderHeader
                  ? ProfileAvatar(
                      name: msg.senderName,
                      imageUrl: msg.senderAvatarUrl ?? peerAvatar,
                      radius: 14,
                      showBorder: false,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (showSenderHeader)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(
                      msg.senderName,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.72,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isMe
                        ? AppColors.neonLimeCard
                        : const Color(0xFF0E1A2E),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMe ? 18 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 18),
                    ),
                    border: isMe
                        ? null
                        : Border.all(
                            color: const Color(0xFF1B2C42),
                            width: 1.1,
                          ),
                  ),
                  child: Column(
                    crossAxisAlignment: isMe
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.text,
                        style: TextStyle(
                          color: isMe ? AppColors.deepNavy : Colors.white,
                          fontSize: 13.5,
                          fontWeight: isMe ? FontWeight.w600 : FontWeight.w500,
                          height: 1.38,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        timeStr,
                        style: TextStyle(
                          color: isMe
                              ? AppColors.deepNavy.withValues(alpha: 0.65)
                              : AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
