import 'user_model.dart';
import 'message_model.dart';

class ChatModel {
  final String id;
  final String name;
  final String? avatarUrl;
  final List<UserModel> members;
  final MessageModel? lastMessage;
  final int unreadCount;
  final bool isGroup;
  final bool isBroadcast;
  final bool isPinned;
  final bool isMuted;
  final DateTime? muteUntil;
  final bool isLocked;
  final bool isHidden;
  final String? customWallpaperPath;
  final Duration? disappearingMessagesDuration;

  const ChatModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.members,
    this.lastMessage,
    this.unreadCount = 0,
    this.isGroup = false,
    this.isBroadcast = false,
    this.isPinned = false,
    this.isMuted = false,
    this.muteUntil,
    this.isLocked = false,
    this.isHidden = false,
    this.customWallpaperPath,
    this.disappearingMessagesDuration,
  });

  ChatModel copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    List<UserModel>? members,
    MessageModel? lastMessage,
    int? unreadCount,
    bool? isGroup,
    bool? isBroadcast,
    bool? isPinned,
    bool? isMuted,
    DateTime? muteUntil,
    bool? isLocked,
    bool? isHidden,
    String? customWallpaperPath,
    Duration? disappearingMessagesDuration,
  }) {
    return ChatModel(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      members: members ?? this.members,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      isGroup: isGroup ?? this.isGroup,
      isBroadcast: isBroadcast ?? this.isBroadcast,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
      muteUntil: muteUntil ?? this.muteUntil,
      isLocked: isLocked ?? this.isLocked,
      isHidden: isHidden ?? this.isHidden,
      customWallpaperPath: customWallpaperPath ?? this.customWallpaperPath,
      disappearingMessagesDuration: disappearingMessagesDuration ?? this.disappearingMessagesDuration,
    );
  }
}
