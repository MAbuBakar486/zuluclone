import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app_constants.dart';
import '../../../models/message_model.dart';
import '../../../widgets/contact_avatar.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isGroup;
  final ValueChanged<MessageModel> onSwipeReply;
  final Function(MessageModel, String) onReact;
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isGroup,
    required this.onSwipeReply,
    required this.onReact,
    this.onLongPress,
  });

  bool get _isSelf => message.senderId == 'self';

  String _formatTime(DateTime time) {
    return DateFormat('hh:mm a').format(time);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alignment = _isSelf ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = _isSelf
        ? (isDark ? zuluappPRIMARYcolor : zuluappCHATBUBBLEcolor)
        : (isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white);

    final textColor = isDark ? zuluappWhite : zuluappBlack;

    return Dismissible(
      key: Key('swipe_reply_${message.id}'),
      direction: DismissDirection.startToEnd,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: Icon(Icons.reply, color: zuluappPRIMARYcolor),
      ),
      confirmDismiss: (direction) async {
        onSwipeReply(message);
        return false; // Prevent actual dismissal of message row
      },
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          width: double.infinity,
          alignment: alignment,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            crossAxisAlignment: _isSelf ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              // Bubble box
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                ),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(12),
                    topRight: const Radius.circular(12),
                    bottomLeft: _isSelf ? const Radius.circular(12) : Radius.zero,
                    bottomRight: _isSelf ? Radius.zero : const Radius.circular(12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 1,
                      offset: const Offset(0, 1),
                    )
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Sender Name (For group received messages)
                      if (!_isSelf && isGroup)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: Text(
                            message.senderName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: zuluappPRIMARYcolor,
                            ),
                          ),
                        ),

                      // Forwarded label
                      if (message.isForwarded)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.reply, size: 12, color: zuluappGrey),
                              const SizedBox(width: 4),
                              Text(
                                'Forwarded',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  fontSize: 11,
                                  color: zuluappGrey,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Reply Quote Preview
                      if (message.repliedToId != null)
                        _buildQuotePreview(isDark),

                      // Message Body Content (Media / Text)
                      _buildMessageContent(context, textColor, isDark),

                      // Timestamp and Ticks
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (message.isStarred)
                            Icon(Icons.star, size: 11, color: zuluappGrey),
                          const SizedBox(width: 4),
                          Text(
                            _formatTime(message.timestamp),
                            style: TextStyle(fontSize: 10, color: zuluappGrey),
                          ),
                          if (_isSelf) ...[
                            const SizedBox(width: 4),
                            _buildTicksIcon(message.status),
                          ]
                        ],
                      )
                    ],
                  ),
                ),
              ),

              // Reactions list below bubble
              if (message.reactions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2.0, left: 4.0, right: 4.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: message.reactions.map((emoji) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? zuluappDIALOGColorDarkMode : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.black12, width: 0.5),
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 11)),
                      );
                    }).toList(),
                  ),
                )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuotePreview(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(6),
        border: Border(
          left: BorderSide(
            color: zuluappPRIMARYcolor,
            width: 4,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.repliedToSenderName ?? '',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: zuluappPRIMARYcolor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message.repliedToText ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context, Color textColor, bool isDark) {
    switch (message.type) {
      case MessageType.text:
        return Text(
          message.text,
          style: TextStyle(fontSize: 15, color: textColor),
        );

      case MessageType.image:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                message.mediaUrl ?? 'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=500',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Image.asset(
                  'assets/images/img_not_available.jpeg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            if (message.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(message.text, style: TextStyle(fontSize: 15, color: textColor)),
            ]
          ],
        );

      case MessageType.video:
        return Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                message.mediaUrl ?? 'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=500',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Image.asset(
                  'assets/images/img_not_available.jpeg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            CircleAvatar(
              backgroundColor: Colors.black54,
              radius: 24,
              child: const Icon(Icons.play_arrow, color: Colors.white, size: 28),
            ),
            Positioned(
              bottom: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _formatDuration(message.mediaDuration ?? const Duration(seconds: 120)),
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            )
          ],
        );

      case MessageType.document:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file, color: zuluappPRIMARYcolor, size: 36),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.fileName ?? 'Document.pdf',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.mediaSize ?? '2.4 MB',
                    style: TextStyle(fontSize: 11, color: zuluappGrey),
                  ),
                ],
              ),
            )
          ],
        );

      case MessageType.audio:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Colors.transparent,
              child: Icon(Icons.play_arrow, color: Colors.green),
            ),
            const SizedBox(width: 8),
            // Waveform animation mock
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(15, (index) {
                      final h = 4.0 + (index % 3) * 6.0;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        width: 2,
                        height: h,
                        color: index < 8 ? Colors.green : zuluappGrey.withOpacity(0.5),
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDuration(message.mediaDuration ?? const Duration(seconds: 45)),
                    style: TextStyle(fontSize: 11, color: zuluappGrey),
                  ),
                ],
              ),
            )
          ],
        );

      case MessageType.location:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/mapview.jpg',
                width: 200,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 200,
                  height: 120,
                  color: zuluappGrey.withOpacity(0.3),
                  child: Icon(Icons.map, color: zuluappGrey),
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '📍 Shared Location',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        );

      case MessageType.contact:
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: zuluappPRIMARYcolor.withOpacity(0.1),
                child: Icon(Icons.person, color: zuluappPRIMARYcolor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.contactName ?? 'John Doe',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message.contactPhone ?? '+44 7911 000000',
                      style: TextStyle(fontSize: 12, color: zuluappGrey),
                    ),
                  ],
                ),
              )
            ],
          ),
        );
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  Widget _buildTicksIcon(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
        return Icon(Icons.access_time, size: 13, color: zuluappGrey);
      case MessageStatus.sent:
        return Icon(Icons.check, size: 13, color: zuluappGrey);
      case MessageStatus.received:
        return Icon(Icons.done_all, size: 13, color: zuluappGrey);
      case MessageStatus.read:
        return const Icon(Icons.done_all, size: 13, color: Colors.blue);
    }
  }
}
