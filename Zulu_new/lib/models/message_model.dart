enum MessageType {
  text,
  image,
  video,
  document,
  location,
  contact,
  audio,
}

enum MessageStatus {
  sending,
  pending,
  sent,
  received,
  read,
  failed,
}

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final MessageType type;
  final MessageStatus status;
  final String? mediaUrl;
  final String? mediaSize;
  final Duration? mediaDuration;
  final String? fileName;
  final double? latitude;
  final double? longitude;
  final bool? isLiveLocation;
  final DateTime? liveLocationUntil;
  final String? contactName;
  final String? contactPhone;
  final List<String> reactions;
  final String? repliedToId;
  final String? repliedToText;
  final String? repliedToSenderName;
  final MessageType? repliedToType;
  final bool isForwarded;
  final bool isStarred;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
    required this.type,
    this.status = MessageStatus.sent,
    this.mediaUrl,
    this.mediaSize,
    this.mediaDuration,
    this.fileName,
    this.latitude,
    this.longitude,
    this.isLiveLocation,
    this.liveLocationUntil,
    this.contactName,
    this.contactPhone,
    this.reactions = const [],
    this.repliedToId,
    this.repliedToText,
    this.repliedToSenderName,
    this.repliedToType,
    this.isForwarded = false,
    this.isStarred = false,
  });

  MessageModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? text,
    DateTime? timestamp,
    MessageType? type,
    MessageStatus? status,
    String? mediaUrl,
    String? mediaSize,
    Duration? mediaDuration,
    String? fileName,
    double? latitude,
    double? longitude,
    bool? isLiveLocation,
    DateTime? liveLocationUntil,
    String? contactName,
    String? contactPhone,
    List<String>? reactions,
    String? repliedToId,
    String? repliedToText,
    String? repliedToSenderName,
    MessageType? repliedToType,
    bool? isForwarded,
    bool? isStarred,
  }) {
    return MessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      status: status ?? this.status,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      mediaSize: mediaSize ?? this.mediaSize,
      mediaDuration: mediaDuration ?? this.mediaDuration,
      fileName: fileName ?? this.fileName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isLiveLocation: isLiveLocation ?? this.isLiveLocation,
      liveLocationUntil: liveLocationUntil ?? this.liveLocationUntil,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      reactions: reactions ?? this.reactions,
      repliedToId: repliedToId ?? this.repliedToId,
      repliedToText: repliedToText ?? this.repliedToText,
      repliedToSenderName: repliedToSenderName ?? this.repliedToSenderName,
      repliedToType: repliedToType ?? this.repliedToType,
      isForwarded: isForwarded ?? this.isForwarded,
      isStarred: isStarred ?? this.isStarred,
    );
  }
}
