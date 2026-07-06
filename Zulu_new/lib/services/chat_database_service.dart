import 'package:isar_community/isar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../models/isar_models.dart';

final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError('Isar not initialized');
});

class ChatDatabaseService {
  final Isar isar;
  ChatDatabaseService(this.isar);

  List<ChatModel> get chats {
    final isarChats = isar.collection<IsarChat>().where().findAllSync();
    return isarChats.map(_fromIsarChat).toList();
  }

  ChatModel? getChat(String chatId) {
    final isarChat = isar.collection<IsarChat>().filter().idEqualTo(chatId).findFirstSync();
    return isarChat != null ? _fromIsarChat(isarChat) : null;
  }

  List<MessageModel> getMessages(String chatId) {
    final isarMessages = isar.collection<IsarMessage>()
        .filter()
        .chatIdEqualTo(chatId)
        .sortByTimestamp()
        .findAllSync();
    return isarMessages.map(_fromIsarMessage).toList();
  }

  void upsertChat(ChatModel chat) {
    isar.writeTxnSync(() {
      final isarChat = _toIsarChat(chat);
      // Find existing by index if possible, or just put (it replaces by index)
      isar.collection<IsarChat>().putSync(isarChat);
    });
  }

  void upsertMessages(String chatId, List<MessageModel> messages) {
    isar.writeTxnSync(() {
      for (var msg in messages) {
        final isarMsg = _toIsarMessage(chatId, msg);
        isar.collection<IsarMessage>().putSync(isarMsg);
      }
    });
  }

  void deleteChat(String chatId) {
    isar.writeTxnSync(() {
      isar.collection<IsarChat>().filter().idEqualTo(chatId).deleteAllSync();
      isar.collection<IsarMessage>().filter().chatIdEqualTo(chatId).deleteAllSync();
    });
  }

  void clearChat(String chatId) {
    isar.writeTxnSync(() {
      isar.collection<IsarMessage>().filter().chatIdEqualTo(chatId).deleteAllSync();
      final chat = isar.collection<IsarChat>().filter().idEqualTo(chatId).findFirstSync();
      if (chat != null) {
        chat.lastMessageId = null;
        chat.lastMessageText = null;
        chat.unreadCount = 0;
        isar.collection<IsarChat>().putSync(chat);
      }
    });
  }

  ChatModel _fromIsarChat(IsarChat ic) {
    final memberIds = ic.memberIds ?? [];
    return ChatModel(
      id: ic.id ?? '',
      name: ic.name ?? '',
      avatarUrl: ic.avatarUrl,
      members: ic.isGroup || ic.isBroadcast 
        ? memberIds.map((id) => UserModel(id: id, name: '', username: '', about: '', phoneNumber: '')).toList()
        : [
            const UserModel(id: 'self', name: 'Me', username: 'me', about: '', phoneNumber: ''),
            UserModel(
              id: memberIds.firstWhere((id) => id != 'self', orElse: () => ic.id ?? ''),
              name: ic.name ?? '',
              username: (ic.name ?? '').toLowerCase().replaceAll(' ', '_'),
              about: ic.peerAbout ?? '',
              phoneNumber: ic.peerPhone ?? '',
              avatarUrl: ic.avatarUrl,
            )
          ],
      unreadCount: ic.unreadCount,
      isGroup: ic.isGroup,
      isBroadcast: ic.isBroadcast,
      isPinned: ic.isPinned,
      isMuted: ic.isMuted,
      muteUntil: ic.muteUntil != null ? DateTime.fromMillisecondsSinceEpoch(ic.muteUntil!) : null,
      isLocked: ic.isLocked,
      isHidden: ic.isHidden,
      customWallpaperPath: ic.customWallpaperPath,
      disappearingMessagesDuration: ic.disappearingDurationSeconds != null ? Duration(seconds: ic.disappearingDurationSeconds!) : null,
      lastMessage: ic.lastMessageId != null ? MessageModel(
        id: ic.lastMessageId!,
        senderId: '',
        senderName: ic.lastMessageSenderName ?? '',
        text: ic.lastMessageText ?? '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(ic.lastMessageTime ?? 0),
        type: MessageType.values[ic.lastMessageType ?? 0],
      ) : null,
    );
  }

  IsarChat _toIsarChat(ChatModel c) {
    UserModel? other;
    if (!c.isGroup && !c.isBroadcast) {
      other = c.members.firstWhere((m) => m.id != 'self', orElse: () => c.members.first);
    }

    final ic = IsarChat()
      ..id = c.id
      ..name = c.name
      ..avatarUrl = c.avatarUrl
      ..peerAbout = other?.about
      ..peerPhone = other?.phoneNumber
      ..memberIds = c.members.map((m) => m.id).toList()
      ..unreadCount = c.unreadCount
      ..isGroup = c.isGroup
      ..isBroadcast = c.isBroadcast
      ..isPinned = c.isPinned
      ..isMuted = c.isMuted
      ..muteUntil = c.muteUntil?.millisecondsSinceEpoch
      ..isLocked = c.isLocked
      ..isHidden = c.isHidden
      ..customWallpaperPath = c.customWallpaperPath
      ..disappearingDurationSeconds = c.disappearingMessagesDuration?.inSeconds;
    
    if (c.lastMessage != null) {
      ic.lastMessageId = c.lastMessage!.id;
      ic.lastMessageText = c.lastMessage!.text;
      ic.lastMessageTime = c.lastMessage!.timestamp.millisecondsSinceEpoch;
      ic.lastMessageType = c.lastMessage!.type.index;
      ic.lastMessageSenderName = c.lastMessage!.senderName;
    }
    return ic;
  }

  MessageModel _fromIsarMessage(IsarMessage im) {
    return MessageModel(
      id: im.id ?? '',
      senderId: im.senderId ?? '',
      senderName: im.senderName ?? '',
      text: im.text ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(im.timestamp),
      type: MessageType.values[im.type],
      status: MessageStatus.values[im.status],
      mediaUrl: im.mediaUrl,
      mediaSize: im.mediaSize,
      mediaDuration: im.mediaDurationSeconds != null ? Duration(seconds: im.mediaDurationSeconds!) : null,
      fileName: im.fileName,
      latitude: im.latitude,
      longitude: im.longitude,
      isLiveLocation: im.isLiveLocation,
      liveLocationUntil: im.liveLocationUntil != null ? DateTime.fromMillisecondsSinceEpoch(im.liveLocationUntil!) : null,
      contactName: im.contactName,
      contactPhone: im.contactPhone,
      reactions: im.reactions ?? [],
      repliedToId: im.repliedToId,
      repliedToText: im.repliedToText,
      repliedToSenderName: im.repliedToSenderName,
      repliedToType: im.repliedToType != null ? MessageType.values[im.repliedToType!] : null,
      isForwarded: im.isForwarded,
      isStarred: im.isStarred,
    );
  }

  IsarMessage _toIsarMessage(String chatId, MessageModel m) {
    return IsarMessage()
      ..id = m.id
      ..chatId = chatId
      ..senderId = m.senderId
      ..senderName = m.senderName
      ..text = m.text
      ..timestamp = m.timestamp.millisecondsSinceEpoch
      ..type = m.type.index
      ..status = m.status.index
      ..mediaUrl = m.mediaUrl
      ..mediaSize = m.mediaSize
      ..mediaDurationSeconds = m.mediaDuration?.inSeconds
      ..fileName = m.fileName
      ..latitude = m.latitude
      ..longitude = m.longitude
      ..isLiveLocation = m.isLiveLocation
      ..liveLocationUntil = m.liveLocationUntil?.millisecondsSinceEpoch
      ..contactName = m.contactName
      ..contactPhone = m.contactPhone
      ..reactions = m.reactions
      ..repliedToId = m.repliedToId
      ..repliedToText = m.repliedToText
      ..repliedToSenderName = m.repliedToSenderName
      ..repliedToType = m.repliedToType?.index
      ..isForwarded = m.isForwarded
      ..isStarred = m.isStarred;
  }
}
