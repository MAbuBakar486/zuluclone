import 'user_model.dart';

class StatusItemModel {
  final String id;
  final String? mediaUrl;
  final String? text;
  final DateTime timestamp;
  final int? backgroundColorCode;
  final bool isViewed;

  const StatusItemModel({
    required this.id,
    this.mediaUrl,
    this.text,
    required this.timestamp,
    this.backgroundColorCode,
    this.isViewed = false,
  });

  StatusItemModel copyWith({
    String? id,
    String? mediaUrl,
    String? text,
    DateTime? timestamp,
    int? backgroundColorCode,
    bool? isViewed,
  }) {
    return StatusItemModel(
      id: id ?? this.id,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      backgroundColorCode: backgroundColorCode ?? this.backgroundColorCode,
      isViewed: isViewed ?? this.isViewed,
    );
  }
}

class UserStatusModel {
  final String id;
  final UserModel user;
  final List<StatusItemModel> statuses;
  final DateTime lastUpdated;

  const UserStatusModel({
    required this.id,
    required this.user,
    required this.statuses,
    required this.lastUpdated,
  });

  bool get hasUnviewed => statuses.any((s) => !s.isViewed);

  UserStatusModel copyWith({
    String? id,
    UserModel? user,
    List<StatusItemModel>? statuses,
    DateTime? lastUpdated,
  }) {
    return UserStatusModel(
      id: id ?? this.id,
      user: user ?? this.user,
      statuses: statuses ?? this.statuses,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
