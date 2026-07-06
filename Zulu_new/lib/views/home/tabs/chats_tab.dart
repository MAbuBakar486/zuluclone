import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app_constants.dart';
import '../../../models/chat_model.dart';
import '../../../models/user_model.dart';
import '../../../models/message_model.dart';
import '../../../viewmodels/chat_viewmodel.dart';
import '../../../widgets/contact_avatar.dart';
import '../../../services/localization_service.dart';

class ChatsTab extends ConsumerWidget {
  const ChatsTab({super.key});

  String _formatMessageTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (msgDate == today) {
      return DateFormat('hh:mm a').format(dateTime);
    } else if (msgDate == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('dd/MM/yy').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatState = ref.watch(chatProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final localization = ref.watch(localizationProvider);
    
    // Use the reactive state to get the filtered chats
    final filtered = chatNotifier.filteredChats.where((c) => !c.isHidden).toList();

    return Column(
      children: [
        // Chat List
        Expanded(
          child: chatState.isLoading && filtered.isEmpty && chatState.chats.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? _buildEmptyState(context, localization, isDark)
                  : ListView.builder(
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final chat = filtered[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: _buildDismissibleChatTile(context, chat, chatNotifier, isDark, localization),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDismissibleChatTile(
    BuildContext context,
    ChatModel chat,
    ChatNotifier chatNotifier,
    bool isDark,
    LocalizationService localization,
  ) {
    final otherMember = chat.members.isNotEmpty
        ? chat.members.firstWhere((m) => m.id != 'self', orElse: () => chat.members.first)
        : UserModel(
            id: chat.id,
            name: chat.name,
            username: chat.name.toLowerCase().replaceAll(' ', '_'),
            about: '',
            phoneNumber: '',
            avatarUrl: chat.avatarUrl,
          );

    return Dismissible(
      key: Key(chat.id),
      background: Container(
        color: zuluappPRIMARYcolor.withOpacity(0.8),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Icon(chat.isPinned ? Icons.push_pin_outlined : Icons.push_pin, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              chat.isPinned ? 'Unpin' : 'Pin',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        color: zuluappREDbuttonColor,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Icon(Icons.delete, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              localization.translate('delete'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Swipe Right: Toggle Pin (max 3)
          final pinned = chatNotifier.togglePinChat(chat.id);
          if (!pinned && !chat.isPinned) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You can only pin up to 3 chats.'),
                duration: Duration(seconds: 2),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(chat.isPinned ? 'Chat Unpinned' : 'Chat Pinned'),
                duration: const Duration(seconds: 1),
              ),
            );
          }
          return false; // Don't delete/dismiss row
        } else {
          // Swipe Left: Confirm Delete
          final confirm = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
              title: const Text('Delete Chat'),
              content: Text('Are you sure you want to delete the chat with ${chat.name}?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('Cancel', style: TextStyle(color: zuluappGrey)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text('Delete', style: TextStyle(color: zuluappREDbuttonColor)),
                ),
              ],
            ),
          );
          if (confirm == true) {
            chatNotifier.deleteChat(chat.id);
          }
          return confirm;
        }
      },
      child: ListTile(
        onTap: () {
          if (chat.isLocked) {
            // Ask for mock unlock
            _showUnlockDialog(context, chat, chatNotifier, isDark, localization);
          } else {
            context.push('/chat/${chat.id}');
          }
        },
        leading: ContactAvatar(
          user: otherMember,
          radius: 26,
          heroTag: 'avatar_${chat.id}',
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                chat.name,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isDark ? zuluappWhite : zuluappBlack,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (chat.lastMessage != null)
              Text(
                _formatMessageTime(chat.lastMessage!.timestamp),
                style: TextStyle(
                  fontSize: 12,
                  color: chat.unreadCount > 0 ? zuluappPRIMARYcolor : zuluappGrey,
                  fontWeight: chat.unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Row(
            children: [
              if (chat.isBroadcast)
                Icon(Icons.volume_up, size: 16, color: zuluappGrey)
              else if (chat.lastMessage != null && chat.lastMessage!.senderId == 'self') ...[
                _buildTicksIcon(chat.lastMessage!.status),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: _buildSubtitlePreview(chat, otherMember),
              ),
              if (chat.isMuted)
                Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: Icon(Icons.volume_off, size: 16, color: zuluappGrey.withOpacity(0.6)),
                ),
              if (chat.isPinned)
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Transform.rotate(
                    angle: 0.5,
                    child: Icon(Icons.push_pin, size: 16, color: zuluappGrey.withOpacity(0.8)),
                  ),
                ),
              if (chat.unreadCount > 0)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: zuluappPRIMARYcolor,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${chat.unreadCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitlePreview(ChatModel chat, UserModel otherMember) {
    if (otherMember.isTyping && !chat.isGroup && !chat.isBroadcast) {
      return Text(
        'typing...',
        style: TextStyle(color: zuluappGreenColor500, fontWeight: FontWeight.bold),
      );
    }

    final lastMsg = chat.lastMessage;
    if (lastMsg == null) return const Text('');

    String text = '';
    switch (lastMsg.type) {
      case MessageType.text:
        text = lastMsg.text;
        break;
      case MessageType.image:
        text = '📷 Photo';
        break;
      case MessageType.video:
        text = '🎥 Video';
        break;
      case MessageType.document:
        text = '📄 ${lastMsg.fileName ?? 'Document'}';
        break;
      case MessageType.audio:
        text = '🎙️ Voice note';
        break;
      case MessageType.location:
        text = '📍 Location shared';
        break;
      case MessageType.contact:
        text = '👤 Contact shared';
        break;
    }

    if (chat.isGroup && lastMsg.senderId != 'self') {
      return Text(
        '${lastMsg.senderName}: $text',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: zuluappGrey),
      );
    }

    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: zuluappGrey),
    );
  }

  Widget _buildTicksIcon(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
      case MessageStatus.pending:
        return Icon(Icons.access_time, size: 14, color: zuluappGrey);
      case MessageStatus.sent:
        return Icon(Icons.check, size: 14, color: zuluappGrey);
      case MessageStatus.received:
        return Icon(Icons.done_all, size: 14, color: zuluappGrey);
      case MessageStatus.read:
        return const Icon(Icons.done_all, size: 14, color: Colors.blue);
      case MessageStatus.failed:
        return const Icon(Icons.error_outline, size: 14, color: Colors.red);
    }
  }

  Widget _buildEmptyState(BuildContext context, LocalizationService localization, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 80,
              color: zuluappSECONDARYolor.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              localization.translate('nochats'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? zuluappWhite : zuluappBlack,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              localization.translate('startchat'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: zuluappGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUnlockDialog(
    BuildContext context,
    ChatModel chat,
    ChatNotifier chatNotifier,
    bool isDark,
    LocalizationService localization,
  ) {
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
        title: Row(
          children: [
            Icon(Icons.lock, color: zuluappPRIMARYcolor),
            const SizedBox(width: 8),
            Text(localization.translate('unlockchat')),
          ],
        ),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
          decoration: InputDecoration(
            hintText: 'Enter passcode (default: 1234)',
            hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappGrey)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappPRIMARYcolor)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localization.translate('cancel'), style: TextStyle(color: zuluappGrey)),
          ),
          TextButton(
            onPressed: () {
              if (passwordController.text == '1234') {
                Navigator.pop(context);
                chatNotifier.toggleLockChat(chat.id); // Unlock temporarily or toggle
                context.push('/chat/${chat.id}');
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Incorrect passcode')),
                );
              }
            },
            child: const Text('Unlock', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
