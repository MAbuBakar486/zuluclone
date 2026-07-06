import 'user_model.dart';

class CallLogModel {
  final String id;
  final UserModel contact;
  final DateTime timestamp;
  final bool isOutgoing;
  final bool isMissed;
  final bool isVideo;
  final Duration? duration;

  const CallLogModel({
    required this.id,
    required this.contact,
    required this.timestamp,
    required this.isOutgoing,
    required this.isMissed,
    required this.isVideo,
    this.duration,
  });

  CallLogModel copyWith({
    String? id,
    UserModel? contact,
    DateTime? timestamp,
    bool? isOutgoing,
    bool? isMissed,
    bool? isVideo,
    Duration? duration,
  }) {
    return CallLogModel(
      id: id ?? this.id,
      contact: contact ?? this.contact,
      timestamp: timestamp ?? this.timestamp,
      isOutgoing: isOutgoing ?? this.isOutgoing,
      isMissed: isMissed ?? this.isMissed,
      isVideo: isVideo ?? this.isVideo,
      duration: duration ?? this.duration,
    );
  }
}
