class UserModel {
  final String id;
  final String name;
  final String username;
  final String about;
  final String phoneNumber;
  final String? avatarUrl;
  final bool isOnline;
  final DateTime? lastSeen;
  final bool isTyping;

  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.about,
    required this.phoneNumber,
    this.avatarUrl,
    this.isOnline = false,
    this.lastSeen,
    this.isTyping = false,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? username,
    String? about,
    String? phoneNumber,
    String? avatarUrl,
    bool? isOnline,
    DateTime? lastSeen,
    bool? isTyping,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      about: about ?? this.about,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      isTyping: isTyping ?? this.isTyping,
    );
  }
}
