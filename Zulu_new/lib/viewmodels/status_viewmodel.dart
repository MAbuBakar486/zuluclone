import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/status_model.dart';
import '../models/user_model.dart';

class StatusState {
  final List<UserStatusModel> userStatuses;
  final UserStatusModel? myStatus;

  StatusState({
    this.userStatuses = const [],
    this.myStatus,
  });

  StatusState copyWith({
    List<UserStatusModel>? userStatuses,
    UserStatusModel? myStatus,
  }) {
    return StatusState(
      userStatuses: userStatuses ?? this.userStatuses,
      myStatus: myStatus ?? this.myStatus,
    );
  }
}

class StatusNotifier extends StateNotifier<StatusState> {
  StatusNotifier() : super(StatusState()) {
    _initializeData();
  }

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _statusesSubscription;

  void _initializeData() {
    _statusesSubscription?.cancel();

    final currentUser = FirebaseAuth.instance.currentUser;
    final currentPhone = currentUser?.phoneNumber?.trim();

    state = StatusState(
      userStatuses: const [],
      myStatus: UserStatusModel(
        id: currentPhone ?? 'status_self',
        user: _buildCurrentUserModel(currentUser),
        statuses: const [],
        lastUpdated: DateTime.now(),
      ),
    );

    if (currentPhone == null || currentPhone.isEmpty) return;

    _statusesSubscription = FirebaseFirestore.instance
        .collection('statuses')
        .snapshots()
        .listen((snapshot) {
      final docs = snapshot.docs.where((doc) => doc.data().isNotEmpty).toList();
      final allStatuses = docs.map(_mapDocToUserStatus).whereType<UserStatusModel>().toList();
      final mine = allStatuses.where((status) => status.id == currentPhone).toList();
      final others = allStatuses.where((status) => status.id != currentPhone).toList();

      state = StatusState(
        userStatuses: others,
        myStatus: mine.isNotEmpty
            ? mine.first.copyWith(user: _buildCurrentUserModel(currentUser))
            : UserStatusModel(
                id: currentPhone,
                user: _buildCurrentUserModel(currentUser),
                statuses: const [],
                lastUpdated: DateTime.now(),
              ),
      );
    });
  }

  UserModel _buildCurrentUserModel(User? currentUser) {
    return UserModel(
      id: currentUser?.phoneNumber ?? 'self',
      name: currentUser?.displayName?.isNotEmpty == true ? currentUser!.displayName! : 'Me',
      username: currentUser?.phoneNumber ?? 'me',
      about: '',
      phoneNumber: currentUser?.phoneNumber ?? '',
      avatarUrl: currentUser?.photoURL,
    );
  }

  UserStatusModel? _mapDocToUserStatus(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) return null;

    final phone = (data['phoneNumber'] ?? data['userId'] ?? doc.id).toString();
    final userName = (data['name'] ?? data['userName'] ?? 'Unknown').toString();
    final avatarUrl = data['avatarUrl']?.toString();

    final rawStatuses = data['statuses'];
    final statuses = <StatusItemModel>[];

    if (rawStatuses is List) {
      for (final item in rawStatuses) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item as Map);
        statuses.add(StatusItemModel(
          id: map['id']?.toString() ?? '${phone}_${DateTime.now().millisecondsSinceEpoch}',
          mediaUrl: map['mediaUrl']?.toString(),
          text: map['text']?.toString(),
          timestamp: map['timestamp'] is Timestamp
              ? (map['timestamp'] as Timestamp).toDate()
              : DateTime.tryParse(map['timestamp']?.toString() ?? '') ?? DateTime.now(),
          backgroundColorCode: map['backgroundColorCode'] is int
              ? map['backgroundColorCode'] as int
              : null,
          isViewed: map['isViewed'] == true,
        ));
      }
    }

    return UserStatusModel(
      id: phone,
      user: UserModel(
        id: phone,
        name: userName,
        username: phone,
        about: '',
        phoneNumber: phone,
        avatarUrl: avatarUrl,
      ),
      statuses: statuses,
      lastUpdated: data['lastUpdated'] is Timestamp
          ? (data['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Future<void> addTextStatus(String text, int backgroundColorCode) async {
    final newItem = StatusItemModel(
      id: 'status_item_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      backgroundColorCode: backgroundColorCode,
      timestamp: DateTime.now(),
      isViewed: true,
    );

    final currentStatuses = List<StatusItemModel>.from(state.myStatus?.statuses ?? []);
    currentStatuses.add(newItem);

    final updatedMyStatus = state.myStatus?.copyWith(
      statuses: currentStatuses,
      lastUpdated: DateTime.now(),
    ) ?? UserStatusModel(
      id: 'status_self',
      user: _buildCurrentUserModel(FirebaseAuth.instance.currentUser),
      statuses: [newItem],
      lastUpdated: DateTime.now(),
    );

    state = state.copyWith(myStatus: updatedMyStatus);

    final phone = FirebaseAuth.instance.currentUser?.phoneNumber?.trim();
    if (phone == null || phone.isEmpty) return;

    final docRef = FirebaseFirestore.instance.collection('statuses').doc(phone);
    await docRef.set({
      'phoneNumber': phone,
      'name': updatedMyStatus.user.name,
      'avatarUrl': updatedMyStatus.user.avatarUrl,
      'lastUpdated': Timestamp.fromDate(updatedMyStatus.lastUpdated),
      'statuses': currentStatuses.map((status) => {
        'id': status.id,
        'mediaUrl': status.mediaUrl,
        'text': status.text,
        'timestamp': Timestamp.fromDate(status.timestamp),
        'backgroundColorCode': status.backgroundColorCode,
        'isViewed': status.isViewed,
      }).toList(),
    }, SetOptions(merge: true));
  }

  Future<void> addImageStatus(String imageUrl, String caption) async {
    final newItem = StatusItemModel(
      id: 'status_item_${DateTime.now().millisecondsSinceEpoch}',
      mediaUrl: imageUrl,
      text: caption,
      timestamp: DateTime.now(),
      isViewed: true,
    );

    final currentStatuses = List<StatusItemModel>.from(state.myStatus?.statuses ?? []);
    currentStatuses.add(newItem);

    final updatedMyStatus = state.myStatus?.copyWith(
      statuses: currentStatuses,
      lastUpdated: DateTime.now(),
    ) ?? UserStatusModel(
      id: 'status_self',
      user: _buildCurrentUserModel(FirebaseAuth.instance.currentUser),
      statuses: [newItem],
      lastUpdated: DateTime.now(),
    );

    state = state.copyWith(myStatus: updatedMyStatus);

    final phone = FirebaseAuth.instance.currentUser?.phoneNumber?.trim();
    if (phone == null || phone.isEmpty) return;

    final docRef = FirebaseFirestore.instance.collection('statuses').doc(phone);
    await docRef.set({
      'phoneNumber': phone,
      'name': updatedMyStatus.user.name,
      'avatarUrl': updatedMyStatus.user.avatarUrl,
      'lastUpdated': Timestamp.fromDate(updatedMyStatus.lastUpdated),
      'statuses': currentStatuses.map((status) => {
        'id': status.id,
        'mediaUrl': status.mediaUrl,
        'text': status.text,
        'timestamp': Timestamp.fromDate(status.timestamp),
        'backgroundColorCode': status.backgroundColorCode,
        'isViewed': status.isViewed,
      }).toList(),
    }, SetOptions(merge: true));
  }

  void markStatusItemAsViewed(String userStatusId, String itemId) {
    final updated = state.userStatuses.map((us) {
      if (us.id == userStatusId) {
        final updatedItems = us.statuses.map((item) {
          if (item.id == itemId) {
            return item.copyWith(isViewed: true);
          }
          return item;
        }).toList();
        return us.copyWith(statuses: updatedItems);
      }
      return us;
    }).toList();

    state = state.copyWith(userStatuses: updated);
  }

  void deleteMyStatusItem(String itemId) {
    if (state.myStatus == null) return;
    final current = state.myStatus!.statuses.where((s) => s.id != itemId).toList();
    state = state.copyWith(
      myStatus: state.myStatus!.copyWith(
        statuses: current,
        lastUpdated: DateTime.now(),
      ),
    );
  }

  List<UserStatusModel> get recentUpdates {
    return state.userStatuses.where((us) => us.hasUnviewed).toList()
      ..sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
  }

  List<UserStatusModel> get viewedUpdates {
    return state.userStatuses.where((us) => !us.hasUnviewed).toList()
      ..sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
  }
}

final statusProvider = StateNotifierProvider<StatusNotifier, StatusState>((ref) {
  return StatusNotifier();
});
