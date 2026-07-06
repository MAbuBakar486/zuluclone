import 'dart:async';
import 'package:flutter_riverpod/legacy.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/chat_repository.dart';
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
  final bool isLoading;
  final String? activeChatId;
  final bool isChatLoading; // New: for single chat messages

  ChatState({
    this.chats = const [],
    this.messages = const {},
    this.activeFilter = ChatFilter.all,
    this.searchQuery = '',
    this.isSearchActive = false,
    this.isLoading = false,
    this.activeChatId,
    this.isChatLoading = false,
  });

  ChatState copyWith({
    List<ChatModel>? chats,
    Map<String, List<MessageModel>>? messages,
    ChatFilter? activeFilter,
    String? searchQuery,
    bool? isSearchActive,
    bool? isLoading,
    String? activeChatId,
    bool? isChatLoading,
  }) {
    return ChatState(
      chats: chats ?? this.chats,
      messages: messages ?? this.messages,
      activeFilter: activeFilter ?? this.activeFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      isSearchActive: isSearchActive ?? this.isSearchActive,
      isLoading: isLoading ?? this.isLoading,
      activeChatId: activeChatId ?? this.activeChatId,
      isChatLoading: isChatLoading ?? this.isChatLoading,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final ChatRepository _repository;

  ChatNotifier(this._repository) : super(ChatState()) {
    _initializeData();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;
      unawaited(_initializeData());
    });
  }

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<List<ChatModel>>? _chatsStreamSubscription;
  final Map<String, StreamSubscription<List<MessageModel>>> _messagesSubscriptions = {};

  UserModel _currentUser() {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    return UserModel(
      id: firebaseUser?.phoneNumber ?? 'self',
      name: firebaseUser?.displayName?.isNotEmpty == true ? firebaseUser!.displayName! : MockDataService.currentUser.name,
      username: firebaseUser?.phoneNumber ?? 'me',
      about: '',
      phoneNumber: firebaseUser?.phoneNumber ?? MockDataService.currentUser.phoneNumber,
    );
  }

  Future<void> _initializeData() async {
    final cachedChats = _repository.getChats();
    final hasCachedChats = cachedChats.isNotEmpty;

    _repository.clearCache();
    _chatsStreamSubscription?.cancel();
    for (final sub in _messagesSubscriptions.values) {
      sub.cancel();
    }
    _messagesSubscriptions.clear();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      state = ChatState(
        chats: cachedChats,
        messages: hasCachedChats ? <String, List<MessageModel>>{} : const {},
        isLoading: false,
      );
      return;
    }

    state = state.copyWith(
      chats: cachedChats,
      messages: const {},
      isLoading: !hasCachedChats,
    );
    
    print('ChatVM: firstly all chats loaded');
    
    _chatsStreamSubscription = _repository.getChatsStream().listen((chats) {
      if (!mounted) return;
      // print('ChatVM: All chats loaded (${chats.length} chats)'); // Muting the flicker logs
      state = state.copyWith(chats: chats, isLoading: false);

      if (state.activeChatId != null) {
        _subscribeToChatMessages(state.activeChatId!);
      }
    });
  }

  void _subscribeToChatMessages(String chatId) {
    if (_messagesSubscriptions.containsKey(chatId)) return;

    final chat = state.chats.firstWhere(
      (c) => c.id == chatId,
      orElse: () => ChatModel(id: chatId, name: '', members: const []),
    );

    // Initial loading state for this specific chat
    state = state.copyWith(isChatLoading: state.messages[chatId] == null);

    _messagesSubscriptions[chatId] = _repository
        .getMessagesStream(chatId, isGroup: chat.isGroup, isBroadcast: chat.isBroadcast)
        .listen((messagesList) {
      if (!mounted) return;
      print('ChatVM: then one chat loaded');
      
      final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
      updatedMessages[chatId] = messagesList;
      state = state.copyWith(
        messages: updatedMessages,
        isChatLoading: false,
      );

      if (state.activeChatId == chatId) {
        markMessagesAsSeen(chatId);
      }
    });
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

    if (state.searchQuery.isNotEmpty) {
      list = list.where((c) => c.name.toLowerCase().contains(state.searchQuery.toLowerCase())).toList();
    }

    final pinned = list.where((c) => c.isPinned).toList();
    final unpinned = list.where((c) => !c.isPinned).toList();

    DateTime getMsgTime(ChatModel c) => c.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);

    pinned.sort((a, b) => getMsgTime(b).compareTo(getMsgTime(a)));
    unpinned.sort((a, b) => getMsgTime(b).compareTo(getMsgTime(a)));

    return [...pinned, ...unpinned];
  }

  Future<void> sendMessage({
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
  }) async {
    final sender = _currentUser();
    final chat = state.chats.firstWhere(
      (c) => c.id == chatId,
      orElse: () => ChatModel(id: chatId, name: '', members: const []),
    );

    final newMessage = await _repository.sendMessage(
      chatId: chatId,
      text: text,
      type: type,
      sender: sender,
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
      isGroup: chat.isGroup,
      isBroadcast: chat.isBroadcast,
    );

    // Optimistic local state update
    final currentMsgs = List<MessageModel>.from(state.messages[chatId] ?? []);
    if (!currentMsgs.any((m) => m.id == newMessage.id)) {
      currentMsgs.add(newMessage);
      final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
      updatedMessages[chatId] = currentMsgs;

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

    final updatedChats = state.chats.map((c) {
      if (c.id == chatId && c.lastMessage?.id == messageId) {
        return c.copyWith(lastMessage: c.lastMessage?.copyWith(status: status));
      }
      return c;
    }).toList();

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  /// Toggles pin. Max 3 chats allowed to be pinned (WhatsApp behaviour).
  /// Returns true if the action was applied, false if blocked by the limit.
  bool togglePinChat(String chatId) {
    final chat = state.chats.firstWhere((c) => c.id == chatId,
        orElse: () => ChatModel(id: '', name: '', members: const []));
    if (chat.id.isEmpty) return false;

    // If currently unpinned, check if limit already reached
    if (!chat.isPinned) {
      final pinnedCount = state.chats.where((c) => c.isPinned).length;
      if (pinnedCount >= 3) {
        return false; // blocked – caller should show a snackbar
      }
    }

    // Persist to Firestore
    _repository.togglePinChat(chatId);
    
    // We don't update local state here because getChatsStream will emit updated isPinned
    return true;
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
    _repository.database.deleteChat(chatId);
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
    _repository.database.clearChat(chatId);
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
    final chat = _repository.createGroup(name, selectedContacts);

    final updatedChats = List<ChatModel>.from(state.chats)..add(chat);
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chat.id] = _repository.getMessages(chat.id);

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  void createBroadcast(String name, List<UserModel> selectedContacts) {
    final chat = _repository.createBroadcast(name, selectedContacts);

    final updatedChats = List<ChatModel>.from(state.chats)..add(chat);
    final updatedMessages = Map<String, List<MessageModel>>.from(state.messages);
    updatedMessages[chat.id] = _repository.getMessages(chat.id);

    state = state.copyWith(chats: updatedChats, messages: updatedMessages);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _chatsStreamSubscription?.cancel();
    for (final sub in _messagesSubscriptions.values) {
      sub.cancel();
    }
    _messagesSubscriptions.clear();
    super.dispose();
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

  Future<void> markMessagesAsSeen(String chatId) async {
    await _repository.markMessagesAsSeen(chatId);
    
    // Locally clear unread count for this chat
    if (mounted) {
      final updatedChats = state.chats.map((c) {
        if (c.id == chatId) {
          return c.copyWith(unreadCount: 0);
        }
        return c;
      }).toList();
      state = state.copyWith(chats: updatedChats);
    }
  }

  void setActiveChat(String? chatId) {
    state = state.copyWith(activeChatId: chatId);
    if (chatId != null) {
      // Optimistically clear locally for instant UI update
      final updatedChats = state.chats.map((c) {
        if (c.id == chatId) return c.copyWith(unreadCount: 0);
        return c;
      }).toList();
      state = state.copyWith(chats: updatedChats);

      _subscribeToChatMessages(chatId);
      markMessagesAsSeen(chatId);
    } else {
      print('ChatVM: again all chats loaded');
    }
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final repository = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repository);
});
