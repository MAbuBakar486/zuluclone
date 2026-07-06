import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../app_constants.dart';
import '../../models/chat_model.dart';
import '../../models/message_model.dart';
import '../../models/user_model.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../viewmodels/call_viewmodel.dart';
import '../../widgets/contact_avatar.dart';
import '../../services/localization_service.dart';
import 'widgets/message_bubble.dart';
import 'widgets/chat_input_bar.dart';

class ChatDetailScreen extends ConsumerStatefulWidget {
  final String chatId;

  const ChatDetailScreen({super.key, required this.chatId});

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class EncryptionMarker {
  const EncryptionMarker();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final _scrollController = ScrollController();
  bool _showScrollFab = false;
  MessageModel? _replyingMessage;

  // Cache for performance on large lists
  List<dynamic>? _cachedGroupedList;
  List<MessageModel>? _lastMessages;
  static final _dateFormatter = DateFormat('dd MMMM yyyy');

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    
    // Set active chat and mark messages as seen
    Future.microtask(() {
      ref.read(chatProvider.notifier).setActiveChat(widget.chatId);
    });
  }

  @override
  void dispose() {
    // Clear active chat on exit
    Future.microtask(() {
      ref.read(chatProvider.notifier).setActiveChat(null);
    });
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    setState(() {
      _showScrollFab = offset > 70;
    });
  }

  void _scrollToBottom({bool animated = true}) {
    if (!_scrollController.hasClients) return;
    if (animated) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(0);
    }
  }

  String _getDateGroupString(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (msgDate == today) {
      return 'Today';
    } else if (msgDate == yesterday) {
      return 'Yesterday';
    } else {
      return _dateFormatter.format(dateTime);
    }
  }

  List<dynamic> _groupMessages(List<MessageModel> messages) {
    if (messages.isEmpty) return [const EncryptionMarker()];

    final List<dynamic> grouped = [];
    // We work backwards for reverse:true ListView
    final reversedMsgs = messages.reversed.toList();

    for (int i = 0; i < reversedMsgs.length; i++) {
      final msg = reversedMsgs[i];
      grouped.add(msg);

      final currentHeader = _getDateGroupString(msg.timestamp);
      final nextMsg = i + 1 < reversedMsgs.length ? reversedMsgs[i + 1] : null;
      final nextHeader = nextMsg != null ? _getDateGroupString(nextMsg.timestamp) : null;

      if (currentHeader != nextHeader) {
        grouped.add(currentHeader);
      }
    }

    grouped.add(const EncryptionMarker());
    return grouped;
  }

  String _getChatSubtitle(ChatModel chat, UserModel otherMember) {
    if (chat.isGroup || chat.isBroadcast) {
      if (chat.members.isEmpty) return 'No members';
      return chat.members.map((m) => m.name).join(', ');
    }
    
    if (otherMember.isTyping) return 'typing...';
    if (otherMember.isOnline) return 'online';
    
    if (otherMember.lastSeen != null) {
      final now = DateTime.now();
      final lastSeen = otherMember.lastSeen!;
      final diff = now.difference(lastSeen);
      
      if (diff.inMinutes < 1) return 'last seen just now';
      
      final dateStr = _getDateGroupString(lastSeen);
      final timeStr = DateFormat('hh:mm a').format(lastSeen);
      
      if (dateStr == 'Today') {
        return 'last seen today at $timeStr';
      } else if (dateStr == 'Yesterday') {
        return 'last seen yesterday at $timeStr';
      } else {
        return 'last seen $dateStr at $timeStr';
      }
    }
    
    return 'last seen recently';
  }

  void _handleSend(
    String text,
    MessageType type, {
    String? fileName,
    String? mediaSize,
    Duration? mediaDuration,
    String? mediaUrl,
    double? latitude,
    double? longitude,
    bool? isLiveLocation,
    DateTime? liveLocationUntil,
    String? contactName,
    String? contactPhone,
  }) {
    final replied = _replyingMessage;
    ref.read(chatProvider.notifier).sendMessage(
          chatId: widget.chatId,
          text: text,
          type: type,
          fileName: fileName,
          mediaSize: mediaSize,
          mediaDuration: mediaDuration,
          mediaUrl: mediaUrl,
          latitude: latitude,
          longitude: longitude,
          isLiveLocation: isLiveLocation,
          liveLocationUntil: liveLocationUntil,
          contactName: contactName,
          contactPhone: contactPhone,
          repliedToId: replied?.id,
          repliedToText: replied?.text,
          repliedToSenderName: replied?.senderName,
          repliedToType: replied?.type,
        );

    setState(() {
      _replyingMessage = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _showMuteDialog(ChatModel chat) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Mute Notifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('8 Hours'),
                onTap: () {
                  ref.read(chatProvider.notifier).toggleMuteChat(chat.id, duration: const Duration(hours: 8));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('1 Week'),
                onTap: () {
                  ref.read(chatProvider.notifier).toggleMuteChat(chat.id, duration: const Duration(days: 7));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Always'),
                onTap: () {
                  ref.read(chatProvider.notifier).toggleMuteChat(chat.id, duration: const Duration(days: 3650));
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showWallpaperSheet(ChatModel chat) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Set Wallpaper', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _wallpaperColorItem('Default', null),
                  _wallpaperColorItem('Teal', '0xff004d40'),
                  _wallpaperColorItem('Dark Grey', '0xff1e1e1e'),
                  _wallpaperColorItem('Peach', '0xffffcc80'),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _wallpaperColorItem(String label, String? hexCode) {
    return GestureDetector(
      onTap: () {
        ref.read(chatProvider.notifier).setCustomWallpaper(widget.chatId, hexCode);
        Navigator.pop(context);
      },
      child: Column(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: hexCode != null ? Color(int.parse(hexCode)) : zuluappCHATBACKGROUNDLightMode,
            child: hexCode == null ? const Icon(Icons.refresh, color: Colors.grey) : null,
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatState = ref.watch(chatProvider);
    final localization = ref.watch(localizationProvider);

    // Find the current chat
    final ChatModel chat = chatState.chats.firstWhere(
      (c) => c.id == widget.chatId,
      orElse: () => ChatModel(
        id: widget.chatId,
        name: 'Chat Room',
        members: const [],
        lastMessage: null,
      ),
    );

    final messages = chatState.messages[widget.chatId] ?? [];

    // Memoized grouping for performance
    if (_cachedGroupedList == null || _lastMessages != messages) {
      _lastMessages = messages;
      _cachedGroupedList = _groupMessages(messages);
    }
    final groupedList = _cachedGroupedList!;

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

    // Dynamic background wallpaper color
    Color wallColor = isDark ? zuluappCHATBACKGROUNDDarkMode : zuluappCHATBACKGROUNDLightMode;
    if (chat.customWallpaperPath != null) {
      wallColor = Color(int.parse(chat.customWallpaperPath!));
    }

    return Scaffold(
      backgroundColor: wallColor,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: InkWell(
          onTap: () => context.push('/chat-info/${chat.id}'),
          child: Row(
            children: [
              ContactAvatar(user: otherMember, radius: 18, heroTag: 'avatar_${chat.id}'),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getChatSubtitle(chat, otherMember),
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () {
              ref.read(callProvider.notifier).startCall(otherMember, true);
              context.push('/call-active');
            },
          ),
          IconButton(
            icon: const Icon(Icons.phone),
            onPressed: () {
              ref.read(callProvider.notifier).startCall(otherMember, false);
              context.push('/call-active');
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'mute':
                  _showMuteDialog(chat);
                  break;
                case 'wallpaper':
                  _showWallpaperSheet(chat);
                  break;
                case 'lock':
                  ref.read(chatProvider.notifier).toggleLockChat(chat.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(chat.isLocked ? 'Chat Unlocked' : 'Chat Locked (passcode: 1234)')),
                  );
                  break;
                case 'clear':
                  ref.read(chatProvider.notifier).clearChat(chat.id);
                  break;
                case 'block':
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Contact Blocked')),
                  );
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'mute', child: Text(chat.isMuted ? 'Unmute' : 'Mute Notifications')),
              const PopupMenuItem(value: 'lock', child: Text('Lock Chat')),
              const PopupMenuItem(value: 'wallpaper', child: Text('Wallpaper')),
              const PopupMenuItem(value: 'clear', child: Text('Clear Chat')),
              const PopupMenuItem(value: 'block', child: Text('Block Contact')),
            ],
          )
        ],
      ),
      body: Stack(
        children: [
          // Background wallpaper overlay pattern (simulated)
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.05 : 0.08,
              child: Image.asset(
                isDark ? 'assets/images/background_dark.png' : 'assets/images/background_light.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
          ),

          // Messages View
          Column(
            children: [
              Expanded(
                child: chatState.isChatLoading && messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: 16),
                            Text(
                              localization.translate('loading'),
                              style: TextStyle(color: zuluappGrey),
                            ),
                          ],
                        ),
                      )
                    : Align(
                  alignment: Alignment.topCenter,
                  child: ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    // Performance: disable keepAlives + repaint boundaries for smooth scroll
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: false,
                    itemCount: groupedList.length,
                    itemBuilder: (context, index) {
                    final item = groupedList[index];

                    if (item is EncryptionMarker) {
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 20, horizontal: 30),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xff182229)
                                : const Color(0xfffff9c4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock,
                                size: 12,
                                color: isDark ? const Color(0xffffd279) : Colors.black54,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  localization.translate('chatencryption'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? const Color(0xffffd279) : Colors.black54,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (item is String) {
                      // Date Sep
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.black45 : Colors.white70,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 1)
                            ],
                          ),
                          child: Text(
                            item,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: zuluappGrey,
                            ),
                          ),
                        ),
                      );
                    }

                    if (item is MessageModel) {
                      return MessageBubble(
                        message: item,
                        isGroup: chat.isGroup,
                        onSwipeReply: (msg) {
                          setState(() {
                            _replyingMessage = msg;
                          });
                        },
                        onReact: (msg, emoji) {
                          ref.read(chatProvider.notifier).toggleReaction(chat.id, msg.id, emoji);
                        },
                        onLongPress: () {
                          _showReactionOverlay(context, item);
                        },
                        onStopLiveLocation: () {
                          ref.read(chatProvider.notifier).stopLiveLocation(chat.id, item.id);
                        },
                        onContactMessageTap: (name, phone) {
                          // Look for the contact in existing chats first
                          final normalizedPhone = phone.replaceAll(' ', '');
                          final contactFromChats = chatState.chats
                              .expand((c) => c.members)
                              .where((m) => m.phoneNumber.replaceAll(' ', '') == normalizedPhone)
                              .firstOrNull;

                          final contactPhone = contactFromChats?.phoneNumber ?? normalizedPhone;

                          String getChatId(String currentUserNo, String peerNo) {
                            if ((int.tryParse(currentUserNo) ?? 0) >= (int.tryParse(peerNo) ?? 0)) {
                              return '$currentUserNo-$peerNo';
                            }
                            return '$peerNo-$currentUserNo';
                          }

                          final currentUserNo = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
                          if (currentUserNo.isEmpty) return;

                          final computedChatId = getChatId(currentUserNo, contactPhone);

                          final existing = chatState.chats.firstWhere(
                            (c) => c.id == computedChatId || (!c.isGroup && !c.isBroadcast && c.members.any((m) => m.phoneNumber.replaceAll(' ', '') == normalizedPhone)),
                            orElse: () => ChatModel(id: '', name: '', members: const []),
                          );
                          if (existing.id.isNotEmpty) {
                            context.push('/chat/${existing.id}');
                          } else {
                            ref.read(chatProvider.notifier).sendMessage(chatId: computedChatId, text: 'Say Hi! 👋', type: MessageType.text);
                            context.push('/chat/$computedChatId');
                          }
                        },
                      );
                    }

                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),

              // Bottom Input Bar
              SafeArea(
                bottom: MediaQuery.of(context).viewInsets.bottom == 0,
                child: ChatInputBar(
                  onSend: _handleSend,
                  replyQuoteWidget: _replyingMessage != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _replyingMessage!.senderName,
                              style: TextStyle(fontWeight: FontWeight.bold, color: zuluappPRIMARYcolor),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _replyingMessage!.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: zuluappGrey),
                            ),
                          ],
                        )
                      : null,
                  onCancelReply: () => setState(() => _replyingMessage = null),
                ),
              ),
            ],
          ),

          // Scroll to bottom FAB
          if (_showScrollFab)
            Positioned(
              right: 16,
              bottom: 120,
              child: FloatingActionButton.small(
                onPressed: () => _scrollToBottom(),
                backgroundColor: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
                foregroundColor: zuluappPRIMARYcolor,
                child: const Icon(Icons.keyboard_double_arrow_down),
              ),
            )
        ],
      ),
    );
  }

  void _showReactionOverlay(BuildContext context, MessageModel item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
        contentPadding: const EdgeInsets.all(12),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['👍', '❤️', '😂', '😮', '😢', '🙏'].map((emoji) {
            return GestureDetector(
              onTap: () {
                ref.read(chatProvider.notifier).toggleReaction(widget.chatId, item.id, emoji);
                Navigator.pop(context);
              },
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            );
          }).toList(),
        ),
      ),
    );
  }
}
