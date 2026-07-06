import 'package:isar_community/isar.dart';

part 'isar_models.g.dart';

@collection
class IsarChat {
  Id? isarId;

  @Index(unique: true, replace: true)
  String? id;

  String? name;
  String? avatarUrl;
  String? peerAbout;
  String? peerPhone;
  List<String>? memberIds;
  
  String? lastMessageId;
  String? lastMessageText;
  int? lastMessageTime;
  int? lastMessageType;
  String? lastMessageSenderName;

  int unreadCount = 0;
  bool isGroup = false;
  bool isBroadcast = false;
  bool isPinned = false;
  bool isMuted = false;
  int? muteUntil;
  bool isLocked = false;
  bool isHidden = false;
  String? customWallpaperPath;
  int? disappearingDurationSeconds;
}

@collection
class IsarMessage {
  Id? isarId;

  @Index(unique: true, replace: true)
  String? id;

  @Index()
  String? chatId;

  String? senderId;
  String? senderName;
  String? text;
  
  @Index()
  int timestamp = 0;
  
  int type = 0;
  int status = 0;

  String? mediaUrl;
  String? mediaSize;
  int? mediaDurationSeconds;
  String? fileName;
  double? latitude;
  double? longitude;
  bool? isLiveLocation;
  int? liveLocationUntil;
  String? contactName;
  String? contactPhone;
  List<String>? reactions;

  String? repliedToId;
  String? repliedToText;
  String? repliedToSenderName;
  int? repliedToType;

  bool isForwarded = false;
  bool isStarred = false;
}
