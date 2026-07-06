import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/call_event.dart';
import 'package:flutter_callkit_incoming/entities/call_kit_params.dart';
import 'package:flutter_callkit_incoming/entities/android_params.dart';
import 'package:flutter_callkit_incoming/entities/notification_params.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../viewmodels/call_viewmodel.dart';
import '../models/user_model.dart';
import '../router.dart';
import 'package:flutter/material.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref);
});

class NotificationService extends WidgetsBindingObserver {
  final Ref _ref;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  bool _isForeground = true;

  NotificationService(this._ref);

  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);

    // 1. Request permissions
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Initialize Local Notifications
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Create Notification Channels for Android
    const callChannel = AndroidNotificationChannel(
      'call_channel',
      'Incoming Calls',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('ringtone'),
    );

    const messageChannel = AndroidNotificationChannel(
      'message_channel',
      'Messages',
      importance: Importance.max,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(callChannel);
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(messageChannel);

    // 3. Listen for Foreground Messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 4. Handle App Opened from Notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpenedApp);

    // 5. Check for Initial Message
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationOpenedApp(initialMessage);
    }

    // 6. Bind CallKit Listeners
    _bindCallKitListeners();

    // 7. Check for active calls on startup
    _checkActiveCallsOnStartup();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  Future<void> _checkActiveCallsOnStartup() async {
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      if (calls.isNotEmpty) {
        final activeCall = calls.first;
        if (activeCall.isAccepted == true) {
          final data = Map<String, dynamic>.from(activeCall.extra ?? {});
          _handleCallAccepted(data);
        }
      }
    } catch (e) {
      debugPrint("NotificationService: Error checking active calls: $e");
    }
  }

  void _bindCallKitListeners() {
    FlutterCallkitIncoming.onEvent.listen((event) {
      if (event == null) return;

      if (event is CallEventActionCallAccept) {
        final data = Map<String, dynamic>.from(event.callKitParams.extra ?? {});
        _handleCallAccepted(data);
      } else if (event is CallEventActionCallDecline) {
        final data = Map<String, dynamic>.from(event.callKitParams.extra ?? {});
        _handleCallDecline(data);
      } else if (event is CallEventActionCallEnded) {
        final data = Map<String, dynamic>.from(event.callKitParams.extra ?? {});
        _handleCallDecline(data);
      } else if (event is CallEventActionCallTimeout) {
        _handleCallDecline(null);
      }
    });
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final data = message.data;
    final type = data['type'];

    if (type == 'incoming_call') {
      final callState = _ref.read(callProvider);
      if (callState.status == CallStatus.active) {
        await _showCallWaitingNotification(data);
      } else {
        await showCallkitIncoming(data);
      }
    } else if (type == 'call_ended' || type == 'missed_call') {
      final channelId = data['channelId'] ?? data['id'];
      if (channelId != null) {
        await FlutterCallkitIncoming.endCall(channelId.toString());
      } else {
        await FlutterCallkitIncoming.endAllCalls();
      }
      _ref.read(callProvider.notifier).declineCall(missed: type == 'missed_call');
    } else {
      await _showLocalNotification(message);
    }
  }

  Future<void> _showCallWaitingNotification(Map<String, dynamic> data) async {
    final callerName = data['callerName'] ?? data['sname'] ?? 'Unknown';
    final isVideo = data['isVideo'] == 'true';

    await _localNotifications.show(
      999,
      isVideo ? 'Call Waiting: Video Call' : 'Call Waiting: Audio Call',
      callerName,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'call_channel',
          'Incoming Calls',
          importance: Importance.max,
          priority: Priority.high,
          actions: <AndroidNotificationAction>[
            const AndroidNotificationAction('answer_call', 'Answer', showsUserInterface: true),
            const AndroidNotificationAction('reject_call', 'Reject', cancelNotification: true),
          ],
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: jsonEncode(data),
    );
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final data = message.data;
    final type = data['type'];
    String title = data['title'] ?? message.notification?.title ?? 'New Message';
    String body = data['body'] ?? message.notification?.body ?? '';

    if (type == 'group_message') {
      title = data['groupName'] ?? 'Group';
      body = '${data['senderName'] ?? 'Someone'}: ${data['body'] ?? 'New message'}';
    }

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'message_channel',
          'Messages',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: jsonEncode(data),
    );
  }

  Future<void> showCallkitIncoming(Map<String, dynamic> data) async {
    final uuid = data['channelId'] ?? data['id'] ?? DateTime.now().millisecondsSinceEpoch.toString();
    final callerName = data['callerName'] ?? data['sname'] ?? 'Unknown';
    final isVideo = data['isVideo'] == 'true';

    final params = CallKitParams(
      id: uuid,
      appName: 'ZuluApp',
      nameCaller: callerName,
      type: isVideo ? 1 : 0,
      extra: data,
      android: const AndroidParams(
        ringtonePath: 'ringtone',
        isCustomNotification: true,
        isShowCallID: true,
      ),
    );

    await FlutterCallkitIncoming.showCallkitIncoming(params);

    final contact = UserModel(
      id: data['callerId'] ?? 'unknown',
      name: callerName,
      username: '',
      about: '',
      phoneNumber: data['callerId'] ?? '',
      avatarUrl: data['photoUrl'],
    );
    _ref.read(callProvider.notifier).receiveIncomingCall(contact, isVideo);
  }

  void _handleNotificationOpenedApp(RemoteMessage message) {
    _onNotificationTap(NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      payload: jsonEncode(message.data),
    ));
  }

  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;

    final data = jsonDecode(payload) as Map<String, dynamic>;
    final type = data['type'];

    if (response.actionId == 'answer_call') {
      _handleCallAccepted(data);
    } else if (response.actionId == 'reject_call') {
      _handleCallDecline(data);
    } else {
      if (type == 'message' || type == 'group_message') {
        final chatId = data['peerid'] ?? data['groupId'];
        if (chatId != null) {
          appRouter.push('/chat/$chatId');
        }
      } else if (type == 'incoming_call') {
        _handleCallAccepted(data);
      }
    }
  }

  void _handleCallAccepted(Map<String, dynamic>? data) {
    if (data == null) return;

    final isVideo = data['isVideo'] == 'true';
    final contact = UserModel(
      id: data['callerId'] ?? 'unknown',
      name: data['callerName'] ?? data['sname'] ?? 'Unknown',
      username: '',
      about: '',
      phoneNumber: data['callerId'] ?? '',
      avatarUrl: data['photoUrl'],
    );

    _ref.read(callProvider.notifier).receiveIncomingCall(contact, isVideo);
    _ref.read(callProvider.notifier).acceptCall();

    if (appRouter.canPop()) {
       appRouter.pushReplacement('/call-active');
    } else {
       appRouter.push('/call-active');
    }
  }

  void _handleCallDecline(Map<String, dynamic>? data) async {
    _ref.read(callProvider.notifier).declineCall(missed: true);
    if (data != null) {
      await _rejectCallInFirestore(data);
    }
  }

  Future<void> _rejectCallInFirestore(Map<String, dynamic> data) async {
    final callerId = data['callerId'];
    final receiverId = data['receiverId'];
    if (callerId != null) {
      await FirebaseFirestore.instance.collection('call').doc(callerId).delete();
    }
    if (receiverId != null) {
      await FirebaseFirestore.instance.collection('call').doc(receiverId).delete();
    }
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final data = message.data;
  final type = data['type'];

  if (type == 'incoming_call') {
    final uuid = data['channelId'] ?? data['id'] ?? DateTime.now().millisecondsSinceEpoch.toString();
    final params = CallKitParams(
      id: uuid,
      appName: 'ZuluApp',
      nameCaller: data['callerName'] ?? data['sname'] ?? 'Unknown',
      type: data['isVideo'] == 'true' ? 1 : 0,
      extra: data,
      android: const AndroidParams(
        ringtonePath: 'ringtone',
        isCustomNotification: true,
        isShowCallID: true,
      ),
    );
    await FlutterCallkitIncoming.showCallkitIncoming(params);
  } else if (type == 'call_ended' || type == 'missed_call') {
    await FlutterCallkitIncoming.endAllCalls();
  }
}

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  await Firebase.initializeApp();
  if (response.actionId == 'reject_call') {
    final payload = response.payload;
    if (payload != null) {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final callerId = data['callerId'];
      final receiverId = data['receiverId'];
      if (callerId != null) {
        await FirebaseFirestore.instance.collection('call').doc(callerId).delete();
      }
      if (receiverId != null) {
        await FirebaseFirestore.instance.collection('call').doc(receiverId).delete();
      }
    }
  }
}
