import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/call_log_model.dart';
import '../models/user_model.dart';
import '../services/chat_repository.dart';

enum CallStatus {
  idle,
  dialing,
  ringing,
  active,
  ended,
}

class CallState {
  final List<CallLogModel> callLogs;
  final CallStatus status;
  final UserModel? activeContact;
  final bool isVideo;
  final bool isMuted;
  final bool isSpeaker;
  final bool isCameraEnabled;
  final bool isCameraFlipped;
  final int durationSeconds;
  final Offset pipPosition;

  CallState({
    this.callLogs = const [],
    this.status = CallStatus.idle,
    this.activeContact,
    this.isVideo = false,
    this.isMuted = false,
    this.isSpeaker = false,
    this.isCameraEnabled = true,
    this.isCameraFlipped = false,
    this.durationSeconds = 0,
    this.pipPosition = const Offset(20, 50),
  });

  CallState copyWith({
    List<CallLogModel>? callLogs,
    CallStatus? status,
    UserModel? activeContact,
    bool? isVideo,
    bool? isMuted,
    bool? isSpeaker,
    bool? isCameraEnabled,
    bool? isCameraFlipped,
    int? durationSeconds,
    Offset? pipPosition,
  }) {
    return CallState(
      callLogs: callLogs ?? this.callLogs,
      status: status ?? this.status,
      activeContact: activeContact ?? this.activeContact,
      isVideo: isVideo ?? this.isVideo,
      isMuted: isMuted ?? this.isMuted,
      isSpeaker: isSpeaker ?? this.isSpeaker,
      isCameraEnabled: isCameraEnabled ?? this.isCameraEnabled,
      isCameraFlipped: isCameraFlipped ?? this.isCameraFlipped,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      pipPosition: pipPosition ?? this.pipPosition,
    );
  }
}

class CallNotifier extends StateNotifier<CallState> {
  final ChatRepository _repository;
  StreamSubscription<List<CallLogModel>>? _logsSubscription;

  CallNotifier(this._repository) : super(CallState()) {
    _initializeData();
  }

  Timer? _callTimer;
  Timer? _ringTimer;

  void _initializeData() {
    _logsSubscription?.cancel();
    _logsSubscription = _repository.getCallLogsStream().listen((logs) {
      if (mounted) {
        state = state.copyWith(callLogs: logs);
      }
    });
  }

  void startCall(UserModel contact, bool isVideo) {
    _cleanupTimers();
    state = state.copyWith(
      status: CallStatus.dialing,
      activeContact: contact,
      isVideo: isVideo,
      isMuted: false,
      isSpeaker: isVideo, // Video defaults to speaker
      isCameraEnabled: true,
      isCameraFlipped: false,
      durationSeconds: 0,
    );

    // Simulate dialing for 3 seconds, then becomes active
    _ringTimer = Timer(const Duration(seconds: 3), () {
      if (state.status == CallStatus.dialing) {
        state = state.copyWith(status: CallStatus.active);
        _startDurationTimer();
      }
    });
  }

  void receiveIncomingCall(UserModel contact, bool isVideo) {
    _cleanupTimers();
    state = state.copyWith(
      status: CallStatus.ringing,
      activeContact: contact,
      isVideo: isVideo,
      isMuted: false,
      isSpeaker: false,
      durationSeconds: 0,
    );
  }

  void acceptCall() {
    _cleanupTimers();
    state = state.copyWith(
      status: CallStatus.active,
      isSpeaker: state.isVideo,
    );
    _startDurationTimer();
  }

  void declineCall({bool missed = false}) {
    final contact = state.activeContact;
    if (contact != null) {
      _saveCallLog(contact, isOutgoing: false, isMissed: missed);
    }
    _cleanupTimers();
    state = state.copyWith(status: CallStatus.ended);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) state = state.copyWith(status: CallStatus.idle, activeContact: null);
    });
  }

  void endCall() {
    final contact = state.activeContact;
    if (contact != null && state.status == CallStatus.active) {
      _saveCallLog(contact, isOutgoing: true, isMissed: false);
    }
    _cleanupTimers();
    state = state.copyWith(status: CallStatus.ended);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) state = state.copyWith(status: CallStatus.idle, activeContact: null);
    });
  }

  void _saveCallLog(UserModel contact, {required bool isOutgoing, required bool isMissed}) {
    _repository.saveCallLog(
      peerPhone: contact.phoneNumber,
      isOutgoing: isOutgoing,
      isMissed: isMissed,
      isVideo: state.isVideo,
      duration: state.durationSeconds > 0 ? Duration(seconds: state.durationSeconds) : null,
    );
  }

  void deleteCallLog(String logId) {
    _repository.deleteCallLog(logId);
  }

  void clearCallLogs() {
    _repository.clearCallLogs();
  }

  void toggleMute() {
    state = state.copyWith(isMuted: !state.isMuted);
  }

  void toggleSpeaker() {
    state = state.copyWith(isSpeaker: !state.isSpeaker);
  }

  void toggleCamera() {
    state = state.copyWith(isCameraEnabled: !state.isCameraEnabled);
  }

  void flipCamera() {
    state = state.copyWith(isCameraFlipped: !state.isCameraFlipped);
  }

  void updatePipPosition(Offset newOffset) {
    state = state.copyWith(pipPosition: newOffset);
  }

  void _startDurationTimer() {
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.status == CallStatus.active) {
        state = state.copyWith(durationSeconds: state.durationSeconds + 1);
      } else {
        timer.cancel();
      }
    });
  }

  void _cleanupTimers() {
    _callTimer?.cancel();
    _ringTimer?.cancel();
  }

  @override
  void dispose() {
    _cleanupTimers();
    super.dispose();
  }
}

final callProvider = StateNotifierProvider<CallNotifier, CallState>((ref) {
  final repository = ref.watch(chatRepositoryProvider);
  return CallNotifier(repository);
});
