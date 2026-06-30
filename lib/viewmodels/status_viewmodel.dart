import 'package:flutter_riverpod/legacy.dart';
import '../models/status_model.dart';
import '../services/mock_data_service.dart';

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

  void _initializeData() {
    state = StatusState(
      userStatuses: MockDataService.getMockStatus(),
      myStatus: UserStatusModel(
        id: 'status_self',
        user: MockDataService.currentUser,
        statuses: [],
        lastUpdated: DateTime.now(),
      ),
    );
  }

  void addTextStatus(String text, int backgroundColorCode) {
    final newItem = StatusItemModel(
      id: 'status_item_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      backgroundColorCode: backgroundColorCode,
      timestamp: DateTime.now(),
      isViewed: true, // Own statuses are always "viewed" by self
    );

    final currentStatuses = List<StatusItemModel>.from(state.myStatus?.statuses ?? []);
    currentStatuses.add(newItem);

    final updatedMyStatus = state.myStatus?.copyWith(
      statuses: currentStatuses,
      lastUpdated: DateTime.now(),
    ) ?? UserStatusModel(
      id: 'status_self',
      user: MockDataService.currentUser,
      statuses: [newItem],
      lastUpdated: DateTime.now(),
    );

    state = state.copyWith(myStatus: updatedMyStatus);
  }

  void addImageStatus(String imageUrl, String caption) {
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
      user: MockDataService.currentUser,
      statuses: [newItem],
      lastUpdated: DateTime.now(),
    );

    state = state.copyWith(myStatus: updatedMyStatus);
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
