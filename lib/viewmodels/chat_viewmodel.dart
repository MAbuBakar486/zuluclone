import 'package:flutter_riverpod/legacy.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/mock_data_service.dart';

enum ChatFilter {
  all,
  unread,
  chats,
  groups,
  broadcasts,
}

class ChatState {
  final List<ChatModel> chats;
  final Map<String, List<MessageModel>> messages;
  final ChatFilter activeFilter;
  final String searchQuery;
  final bool isSearchActive;

  ChatState({
    this.chats = const [],
    this.messages = const {},
    this.activeFilter = ChatFilter.all,
    this.searchQuery = '',
    this.isSearchActive = false,
  });

  ChatState copyWith({
    List<ChatModel>? chats,
    Map<String, List<MessageModel>>? messages,
    ChatFilter? activeFilter,
    String? searchQuery,
    bool? isSearchActive,
  }) {
    return ChatState(
      chats: chats ?? this.chats,
      messages: messages ?? this.messages,
      activeFilter: activeFilter ?? this.activeFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      isSearchActive: isSearchActive ?? this.isSearchActive,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier() : super(ChatState()) {
    _initializeData();
  }

  void _initializeData() {
    state = ChatState(
      chats: MockDataService.getMockChats(),
      messages: MockDataService.getMockMessages(),
    );
  }

  void setFilter(ChatFilter filter) {
    state = state.copyWith(activeFilter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleSearchActive(bool isActive) {
    state = state.copyWith(isSearchActive: isActive, searchQuery: isActive ? state.searchQuery : '');
  }

  List<ChatModel> get filteredChats {
    List<ChatModel> list = state.chats;

    // Filter by category
    switch (state.activeFilter) {
      case ChatFilter.all:
        break;
      case ChatFilter.unread:
        list = list.where((c) => c.unreadCount > 0).toList();
        break;
      case ChatFilter.chats:
        list = list.where((c) => !c.isGroup && !c.isBroadcast).toList();
        break;
      case ChatFilter.groups:
        list = list.where((c) => c.isGroup).toList();
        break;
      case ChatFilter.broadcasts:
        list = list.where((c) => c.isBroadcast).toList();
        break;
    }

    // Filter by search query
    if (state.searchQuery.isNotEmpty) {
      list = list.where((c) => c.name.toLowerCase().contains(state.searchQuery.toLowerCase())).toList();
    }

    // Sort: Pinned first (descending timestamp), then unpinned by recency
    final pinned = list.where((c) => c.isPinned).toList();
    final unpinned = list.where((c) => !c.isPinned).toList();

    DateTime getMsgTime(ChatModel c) => c.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);

    pinned.sort((a, b) => getMsgTime(b).compareTo(getMsgTime(a)));
    unpinned.sort((a, b) => getMsgTime(b).compareTo(getMsgTime(a)));

    return [...pinned, ...unpinned];
  }

  void sendMessage({
    required String chatId,
    required String text,
    required MessageType type,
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
    String? repliedToId,
    String? repliedToText,
    String? repliedToSenderName,
    MessageType? repliedToType,
  }) {
    final messageId = 'msg_${DateTime.now().millisecondsSinceEpoch}';
    final newMessage = MessageModel(
      id: messageId,
      senderId: 'self',
      senderName: MockDataService.currentUser.name,
      text: text,
      timestamp: DateTime.now(),
      type: type,
      status: MessageStatus.sending,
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
      repliedToId: repliedToId,
      repliedToText: repliedToText,
      repliedToSenderName: repliedToSenderName,
      repliedToType: repliedToType,
    );

    // Update messages
    final currentMsgs = List<MessageModel>.from(state.messages[chatId] ?? []);
    currentMsgs.add(newMessage);
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = currentMsgs;

    // Update last message in Chat list
    final updatedChats = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(
          lastMessage: newMessage,
          unreadCount: 0,
        );
      }
      return c;
    }).toList();

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);

    // Simulate sent status transition
    Future.delayed(const Duration(seconds: 1), () {
      _updateMessageStatus(chatId, messageId, MessageStatus.sent);
    });

    // Simulate read status transition (if recipient is online)
    final chat = state.chats.firstWhere((c) => c.id == chatId);
    final isOnline = chat.isGroup ? false : chat.members.any((m) => m.id != 'self' && m.isOnline);
    if (isOnline) {
      Future.delayed(const Duration(seconds: 2), () {
        _updateMessageStatus(chatId, messageId, MessageStatus.read);
      });

      // Simulate a reply
      Future.delayed(const Duration(seconds: 4), () {
        simulateReply(chatId);
      });
    }
  }

  void _updateMessageStatus(String chatId, String messageId, MessageStatus status) {
    if (!mounted) return;
    final currentMsgs = state.messages[chatId];
    if (currentMsgs == null) return;

    final updated = currentMsgs.map((m) {
      if (m.id == messageId) {
        return m.copyWith(status: status);
      }
      return m;
    }).toList();

    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = updated;

    // Update last message in chat if applicable
    final updatedChats = state.chats.map((c) {
      if (c.id == chatId && c.lastMessage?.id == messageId) {
        return c.copyWith(lastMessage: c.lastMessage?.copyWith(status: status));
      }
      return c;
    }).toList();

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void simulateReply(String chatId) {
    if (!mounted) return;
    final chat = state.chats.firstWhere((c) => c.id == chatId);
    if (chat.isGroup) return;

    final sender = chat.members.firstWhere((m) => m.id != 'self');
    final messageId = 'msg_reply_${DateTime.now().millisecondsSinceEpoch}';
    final replyMessage = MessageModel(
      id: messageId,
      senderId: sender.id,
      senderName: sender.name,
      text: 'Thanks! That works. Let\'s sync up soon.',
      timestamp: DateTime.now(),
      type: MessageType.text,
      status: MessageStatus.read,
    );

    final currentMsgs = List<MessageModel>.from(state.messages[chatId] ?? []);
    currentMsgs.add(replyMessage);
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = currentMsgs;

    final updatedChats = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(
          lastMessage: replyMessage,
          unreadCount: c.unreadCount + 1,
        );
      }
      return c;
    }).toList();

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void togglePinChat(String chatId) {
    final updated = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(isPinned: !c.isPinned);
      }
      return c;
    }).toList();
    state = state.copyWith(chats: updated);
  }

  void toggleMuteChat(String chatId, {Duration duration = const Duration(hours: 8)}) {
    final updated = state.chats.map((c) {
      if (c.id == chatId) {
        final mute = !c.isMuted;
        return c.copyWith(
          isMuted: mute,
          muteUntil: mute ? DateTime.now().add(duration) : null,
        );
      }
      return c;
    }).toList();
    state = state.copyWith(chats: updated);
  }

  void deleteChat(String chatId) {
    final updatedChats = state.chats.where((c) => c.id != chatId).toList();
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages.remove(chatId);
    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void toggleLockChat(String chatId) {
    final updated = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(isLocked: !c.isLocked);
      }
      return c;
    }).toList();
    state = state.copyWith(chats: updated);
  }

  void toggleHideChat(String chatId) {
    final updated = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(isHidden: !c.isHidden);
      }
      return c;
    }).toList();
    state = state.copyWith(chats: updated);
  }

  void clearChat(String chatId) {
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = [];

    final updatedChats = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(lastMessage: null, unreadCount: 0);
      }
      return c;
    }).toList();

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void setCustomWallpaper(String chatId, String? path) {
    final updated = state.chats.map((c) {
      if (c.id == chatId) {
        return c.copyWith(customWallpaperPath: path);
      }
      return c;
    }).toList();
    state = state.copyWith(chats: updated);
  }

  void toggleReaction(String chatId, String messageId, String emoji) {
    final currentMsgs = state.messages[chatId];
    if (currentMsgs == null) return;

    final updated = currentMsgs.map((m) {
      if (m.id == messageId) {
        final currentReactions = List<String>.from(m.reactions);
        if (currentReactions.contains(emoji)) {
          currentReactions.remove(emoji);
        } else {
          currentReactions.add(emoji);
        }
        return m.copyWith(reactions: currentReactions);
      }
      return m;
    }).toList();

    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = updated;

    state = state.copyWith(messages: updatedMessages);
  }

  void createGroup(String name, List<UserModel> selectedContacts) {
    final chatId = 'group_${DateTime.now().millisecondsSinceEpoch}';
    final chat = ChatModel(
      id: chatId,
      name: name,
      members: [MockDataService.currentUser, ...selectedContacts],
      isGroup: true,
      unreadCount: 0,
      lastMessage: MessageModel(
        id: 'msg_grp_init',
        senderId: 'self',
        senderName: 'System',
        text: 'You created group "$name"',
        timestamp: DateTime.now(),
        type: MessageType.text,
        status: MessageStatus.read,
      ),
    );

    final updatedChats = List<ChatModel>.from(state.chats)..add(chat);
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = [chat.lastMessage!];

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void createBroadcast(String name, List<UserModel> selectedContacts) {
    final chatId = 'broadcast_${DateTime.now().millisecondsSinceEpoch}';
    final chat = ChatModel(
      id: chatId,
      name: name,
      members: [MockDataService.currentUser, ...selectedContacts],
      isBroadcast: true,
      unreadCount: 0,
      lastMessage: MessageModel(
        id: 'msg_bc_init',
        senderId: 'self',
        senderName: 'System',
        text: 'You created a broadcast list with ${selectedContacts.length} recipients',
        timestamp: DateTime.now(),
        type: MessageType.text,
        status: MessageStatus.sent,
      ),
    );

    final updatedChats = List<ChatModel>.from(state.chats)..add(chat);
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = [chat.lastMessage!];

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void stopLiveLocation(String chatId, String messageId) {
    if (!mounted) return;
    final currentMsgs = state.messages[chatId];
    if (currentMsgs == null) return;

    final updated = currentMsgs.map((m) {
      if (m.id == messageId) {
        return m.copyWith(liveLocationUntil: DateTime.now());
      }
      return m;
    }).toList();

    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chatId] = updated;

    state = state.copyWith(messages: updatedMessages);
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  return ChatNotifier();
});
