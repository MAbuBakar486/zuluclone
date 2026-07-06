import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/call_log_model.dart';
import '../models/user_model.dart';
import 'chat_database_service.dart';
import 'E2EE/e2ee.dart';
import 'aes_encryption.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final isar = ref.watch(isarProvider);
  return ChatRepository(
    database: ChatDatabaseService(isar),
    useFirestore: true,
  );
});

class ChatRepository {
  ChatRepository({required this.database, this.useFirestore = true});

  final ChatDatabaseService database;
  final bool useFirestore;
  final _storage = const FlutterSecureStorage();

  // In-memory cache for E2EE keys to avoid async race conditions
  String? _cachedPrivateKey;
  final Map<String, String> _cachedPeerPubKeys = {};

  List<ChatModel> getChats() => database.chats;
  ChatModel? getChat(String chatId) => database.getChat(chatId);
  List<MessageModel> getMessages(String chatId) => database.getMessages(chatId);

  Future<String?> _currentPhone() async {
    final authPhone = FirebaseAuth.instance.currentUser?.phoneNumber?.trim();
    if (authPhone != null && authPhone.isNotEmpty) return authPhone;
    return _storage.read(key: 'phoneNumber');
  }

  Future<String?> _privateKey() async {
    if (_cachedPrivateKey != null) return _cachedPrivateKey;
    final key = await _storage.read(key: 'privateKey');
    if (key != null) {
      _cachedPrivateKey = key;
    }
    return key;
  }

  String getChatId(String currentUserNo, String peerNo) {
    final u1 = currentUserNo.replaceAll(RegExp(r'\D'), '');
    final u2 = peerNo.replaceAll(RegExp(r'\D'), '');
    final n1 = int.tryParse(u1) ?? 0;
    final n2 = int.tryParse(u2) ?? 0;
    
    if (n1 >= n2) {
      return '$currentUserNo-$peerNo';
    }
    return '$peerNo-$currentUserNo';
  }

  // Stream of direct chats, groups and broadcasts combined
  Stream<List<ChatModel>> getChatsStream() async* {
    // 1. Emit local chats immediately for "WhatsApp like" loading
    yield database.chats;

    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) {
      return;
    }

    final privKey = await _privateKey();

    // Stream 1: Chats accept list (chatsWith)
    final chatsWithStream = FirebaseFirestore.instance
        .collection('users')
        .doc(phone)
        .collection('chatsWith')
        .doc('chatsWith')
        .snapshots();

    // Stream 2: Groups list
    final groupsStream = FirebaseFirestore.instance
        .collection('groups')
        .where('memberslist', arrayContains: phone)
        .snapshots();

    // Stream 3: Broadcasts list
    final broadcastsStream = FirebaseFirestore.instance
        .collection('broadcasts')
        .where('createdby', isEqualTo: phone)
        .snapshots();

    final controller = StreamController<List<ChatModel>>();

    // Initialize from local database for immediate loading
    Map<String, ChatModel> currentChats = {
      for (var chat in database.chats) chat.id: chat
    };
    Map<String, StreamSubscription> subsciptions = {};
    List<String> pinnedIds = currentChats.values
        .where((c) => c.isPinned)
        .map((c) => c.id)
        .toList();
    Timer? emitTimer;
    Timer? initialBootstrapTimer;
    bool initialBootstrapComplete = false;
    String? lastEmittedSignature;

    String _chatSignature(ChatModel chat) {
      return '${chat.id}|${chat.name}|${chat.avatarUrl ?? ''}|${chat.unreadCount}|${chat.isPinned}|${chat.isGroup}|${chat.isBroadcast}|${chat.lastMessage?.id ?? ''}|${chat.lastMessage?.text ?? ''}|${chat.lastMessage?.timestamp.millisecondsSinceEpoch ?? 0}|${chat.isMuted}|${chat.muteUntil?.millisecondsSinceEpoch ?? 0}';
    }

    void emitSnapshot({bool force = false}) {
      final list = currentChats.values.map((c) {
        final updated = c.copyWith(isPinned: pinnedIds.contains(c.id));
        // Persist to local DB when updated from Firestore
        database.upsertChat(updated);
        return updated;
      }).toList();
      DateTime getMsgTime(ChatModel c) => c.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
      list.sort((a, b) => getMsgTime(b).compareTo(getMsgTime(a)));
      final signature = list.map(_chatSignature).join('::');
      if (!force && lastEmittedSignature == signature) return;
      lastEmittedSignature = signature;
      controller.add(list);
    }

    void scheduleEmit({bool force = false}) {
      emitTimer?.cancel();
      // Allow specific updates to trigger emit even during bootstrap
      emitTimer = Timer(const Duration(milliseconds: 150), () => emitSnapshot(force: force));
    }

    void scheduleInitialBootstrapEmit() {
      initialBootstrapTimer?.cancel();
      initialBootstrapTimer = Timer(const Duration(milliseconds: 350), () {
        initialBootstrapComplete = true;
        emitSnapshot(force: true);
      });
    }

    final userStream = FirebaseFirestore.instance.collection('users').doc(phone).snapshots();
    final userSub = userStream.listen((doc) {
      if (doc.exists) {
        pinnedIds = List<String>.from(doc.data()?['pinnedChats'] ?? []);
        scheduleEmit(force: true);
      }
    });

    final mainSub = chatsWithStream.listen((docSnap) async {
      if (!docSnap.exists) return;
      final data = docSnap.data() ?? {};

      // Identify active chat IDs from Firestore
      final activePeers = data.keys.toSet();
      final activeChatIds = activePeers.map((p) => getChatId(phone, p)).toSet();

      // Prune dead chats, but only after initial bootstrap and only if we have data to replace it
      if (initialBootstrapComplete && activeChatIds.isNotEmpty) {
        currentChats.keys.where((k) => 
          !activeChatIds.contains(k) && 
          !k.startsWith('group_') && 
          !k.startsWith('broadcast_')
        ).toList().forEach((k) {
          currentChats.remove(k);
          subsciptions[k]?.cancel();
          subsciptions.remove(k);
        });
      }

      for (final peerPhone in activePeers) {
        final status = data[peerPhone];
        if (status == 0) continue; // Blocked

        final chatId = getChatId(phone, peerPhone);

        if (subsciptions[chatId] == null) {
          // Fetch peer user profile
          final peerDoc = await _getUserDoc(peerPhone);
          if (!peerDoc.exists) continue;
          final peerData = peerDoc.data() ?? {};
          final peerPubKey = peerData['publicKey']?.toString();
          if (peerPubKey != null) {
            _cachedPeerPubKeys[peerPhone] = peerPubKey;
          }

          final peerUser = UserModel(
            id: peerDoc.id,
            name: peerData['name'] ?? peerData['nickname'] ?? peerData['displayName'] ?? peerPhone,
            username: peerData['username'] ?? peerPhone,
            about: peerData['about'] ?? peerData['aboutMe'] ?? '',
            phoneNumber: peerData['phoneNumber'] ?? peerData['phone'] ?? peerPhone,
            avatarUrl: peerData['photoUrl'] ?? peerData['photoURL'] ?? peerData['avatarUrl'],
            isOnline: peerData['isOnline'] == true,
            lastSeen: peerData['lastSeen'] is int 
                ? DateTime.fromMillisecondsSinceEpoch(peerData['lastSeen'])
                : (peerData['lastSeen'] is Timestamp 
                    ? (peerData['lastSeen'] as Timestamp).toDate() 
                    : null),
          );

          currentChats[chatId] = currentChats[chatId] ?? ChatModel(
            id: chatId,
            name: peerUser.name,
            avatarUrl: peerUser.avatarUrl,
            members: [UserModel(id: 'self', name: 'Me', username: 'me', about: '', phoneNumber: phone), peerUser],
            unreadCount: 0,
          );

          // Listen to the last message and status of the chat
          final lastMsgStream = FirebaseFirestore.instance
              .collection('messages')
              .doc(chatId)
              .collection(chatId)
              .orderBy('timestamp', descending: true)
              .limit(1)
              .snapshots();

          // Listen to unread count
          final unreadStream = FirebaseFirestore.instance
              .collection('messages')
              .doc(chatId)
              .collection(chatId)
              .where('to', isEqualTo: phone)
              .where('seen', isEqualTo: false)
              .snapshots();

          subsciptions[chatId] = StreamGroup.merge([
            lastMsgStream.map((event) => {'type': 'msg', 'data': event}),
            unreadStream.map((event) => {'type': 'unread', 'data': event})
          ]).listen((event) {
            final type = event['type'] as String;
            final payload = event['data'];

            // Always fetch the freshest reference from the map
            final existing = currentChats[chatId] ?? ChatModel(
              id: chatId,
              name: peerUser.name,
              avatarUrl: peerUser.avatarUrl,
              members: [UserModel(id: 'self', name: 'Me', username: 'me', about: '', phoneNumber: phone), peerUser],
              unreadCount: 0,
            );

            if (type == 'msg') {
              final snap = payload as QuerySnapshot;
              if (snap.docs.isNotEmpty) {
                final msgDoc = snap.docs.first;
                final lastMsg = _messageFromFirestoreDoc(
                  msgDoc.data() as Map<String, dynamic>,
                  msgDoc.id,
                  privKey,
                  peerPubKey,
                  resolvedPeerPhone: peerPhone,
                );
                currentChats[chatId] = existing.copyWith(lastMessage: lastMsg);
              }
            } else if (type == 'unread') {
              final snap = payload as QuerySnapshot;
              final newCount = snap.docs.length;
              if (existing.unreadCount != newCount) {
                currentChats[chatId] = existing.copyWith(unreadCount: newCount);
              }
            }
            scheduleEmit();
          });
        }
      }
      scheduleInitialBootstrapEmit();
    });

    final groupSub = groupsStream.listen((snap) {
      for (final doc in snap.docs) {
        final data = doc.data();
        final groupId = data['id']?.toString() ?? doc.id;
        final name = data['name']?.toString() ?? 'Group';
        final avatarUrl = data['photourl']?.toString();

        final existing = currentChats[groupId] ?? ChatModel(
          id: groupId,
          name: name,
          avatarUrl: avatarUrl,
          members: const [],
          isGroup: true,
        );

        if (subsciptions[groupId] == null) {
          final lastMsgStream = FirebaseFirestore.instance
              .collection('groups')
              .doc(groupId)
              .collection('groupChats')
              .orderBy('timestamp', descending: true)
              .limit(1)
              .snapshots();

          subsciptions[groupId] = lastMsgStream.listen((event) {
            if (event.docs.isNotEmpty) {
              final msgDoc = event.docs.first;
              final lastMsg = _messageFromFirestoreDoc(
                msgDoc.data(),
                msgDoc.id,
                null,
                null,
                isGroup: true,
              );
              currentChats[groupId] = existing.copyWith(lastMessage: lastMsg);
              if (initialBootstrapComplete) {
                scheduleEmit();
              }
            }
          });
        }
        currentChats[groupId] = existing;
      }
      scheduleInitialBootstrapEmit();
    });

    final broadcastSub = broadcastsStream.listen((snap) {
      for (final doc in snap.docs) {
        final data = doc.data();
        final broadcastId = data['id']?.toString() ?? doc.id;
        final name = data['name']?.toString() ?? 'Broadcast';
        final avatarUrl = data['photourl']?.toString();

        final existing = currentChats[broadcastId] ?? ChatModel(
          id: broadcastId,
          name: name,
          avatarUrl: avatarUrl,
          members: const [],
          isBroadcast: true,
        );

        if (subsciptions[broadcastId] == null) {
          final lastMsgStream = FirebaseFirestore.instance
              .collection('broadcasts')
              .doc(broadcastId)
              .collection('broadcastChats')
              .orderBy('timestamp', descending: true)
              .limit(1)
              .snapshots();

          subsciptions[broadcastId] = lastMsgStream.listen((event) {
            if (event.docs.isNotEmpty) {
              final msgDoc = event.docs.first;
              final lastMsg = _messageFromFirestoreDoc(
                msgDoc.data(),
                msgDoc.id,
                null,
                null,
                isGroup: true,
              );
              currentChats[broadcastId] = existing.copyWith(lastMessage: lastMsg);
              if (initialBootstrapComplete) {
                scheduleEmit();
              }
            }
          });
        }
        currentChats[broadcastId] = existing;
      }
      scheduleInitialBootstrapEmit();
    });

    controller.onCancel = () {
      initialBootstrapTimer?.cancel();
      emitTimer?.cancel();
      userSub.cancel();
      mainSub.cancel();
      groupSub.cancel();
      broadcastSub.cancel();
      for (var sub in subsciptions.values) {
        sub.cancel();
      }
    };

    yield* controller.stream;
  }

  // Stream of messages for a chat
  Stream<List<MessageModel>> getMessagesStream(String chatId, {bool isGroup = false, bool isBroadcast = false}) async* {
    // 1. Emit local messages immediately
    yield database.getMessages(chatId);

    final phone = await _currentPhone();
    final privKey = await _privateKey();

    // Cache private key immediately for use in _messageFromFirestoreDoc
    if (privKey != null) _cachedPrivateKey = privKey;

    String? peerPubKey;
    String? peerPhone;
    if (!isGroup && !isBroadcast) {
      // chatId format: phone1-phone2 (may include '+' country code prefix)
      // Split by first '-' that is not part of the phone number
      // Phone numbers may be like +923001234567, so the chatId is +923001234567-+923009876543
      // We split on '-' but need to handle the leading '+' carefully
      // A valid split point is between two phone-number tokens
      final List<String> rawParts = chatId.split('-');
      // Re-join parts that belong to the same phone (phone starts with digits or '+')
      // The chatId is always: <phone1>-<phone2> where phone1 and phone2 are numeric (no inner dashes)
      // But since phone numbers have no '-', simple split works — '+' is not '-'
      final String cleanCurrent = phone != null ? phone.replaceAll(RegExp(r'\D'), '') : '';

      // Find the peer phone by checking each part
      for (final part in rawParts) {
        final cleanPart = part.replaceAll(RegExp(r'\D'), '');
        if (cleanPart.isNotEmpty && cleanPart != cleanCurrent) {
          peerPhone = part;
          break;
        }
      }
      
      // Fallback for self-chat: if both parts match cleanCurrent, peer is self
      if (peerPhone == null && rawParts.isNotEmpty) {
        peerPhone = rawParts[0];
      }

      if (peerPhone != null && peerPhone.isNotEmpty) {
        // Check cache with and without '+' prefix
        peerPubKey = _cachedPeerPubKeys[peerPhone]
            ?? _cachedPeerPubKeys[peerPhone.startsWith('+') ? peerPhone.substring(1) : '+$peerPhone'];

        if (peerPubKey == null) {
          final peerDoc = await _getUserDoc(peerPhone);
          
          if (peerDoc.exists) {
            peerPubKey = peerDoc.data()?['publicKey']?.toString();
            // Important: Use the actual phone number from the doc if found via variants
            final actualPhone = peerDoc.data()?['phoneNumber'] ?? peerDoc.data()?['phone'] ?? peerPhone;
            if (peerPubKey != null) {
              _cachedPeerPubKeys[actualPhone] = peerPubKey;
              _cachedPeerPubKeys[peerPhone] = peerPubKey; // Also cache with search key
            }
          }

          if (peerPubKey == null) {
            print('E2EE: WARNING — peer public key not found in Firestore for peerPhone: $peerPhone (chatId: $chatId)');
          }
        }
      } else {
        print('E2EE: WARNING — could not determine peerPhone from chatId: $chatId (myPhone: $phone)');
      }
    }

    Query query;
    if (isGroup) {
      query = FirebaseFirestore.instance
          .collection('groups')
          .doc(chatId)
          .collection('groupChats')
          .orderBy('timestamp', descending: false);
    } else if (isBroadcast) {
      query = FirebaseFirestore.instance
          .collection('broadcasts')
          .doc(chatId)
          .collection('broadcastChats')
          .orderBy('timestamp', descending: false);
    } else {
      query = FirebaseFirestore.instance
          .collection('messages')
          .doc(chatId)
          .collection(chatId)
          .orderBy('timestamp', descending: false);
    }

    String? preCalculatedSecret;
    if (!isGroup && !isBroadcast && privKey != null && peerPubKey != null) {
      try {
        preCalculatedSecret = const X25519().calculateSharedSecretSync(
          Key.fromBase64(privKey, false),
          Key.fromBase64(peerPubKey, true),
        ).toBase64();
      } catch (e) {
        print('E2EE: Failed to pre-calculate shared secret for chatId $chatId: $e');
      }
    }

    yield* query.snapshots().map((snapshot) {
      final messages = snapshot.docs.map((doc) {
        return _messageFromFirestoreDoc(
          doc.data() as Map<String, dynamic>,
          doc.id,
          privKey,
          peerPubKey,
          isGroup: isGroup || isBroadcast,
          resolvedPeerPhone: peerPhone,
          preCalculatedSecret: preCalculatedSecret,
        );
      }).toList();
      
      // Save to local DB for next time
      database.upsertMessages(chatId, messages);
      
      return messages;
    });
  }

  Future<MessageModel> sendMessage({
    required String chatId,
    required String text,
    required MessageType type,
    required UserModel sender,
    String? fileName,
    String? mediaSize,
    Duration? mediaDuration,
    String? mediaUrl,
    double? latitude,
    double? longitude,
    bool? isLiveLocation,
    DateTime? liveLocationUntil,
    String? contactName,
    String? contactPhone,
    String? repliedToId,
    String? repliedToText,
    String? repliedToSenderName,
    MessageType? repliedToType,
    bool isGroup = false,
    bool isBroadcast = false,
  }) async {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) {
      throw Exception("User phone not found");
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final messageId = '$timestamp';
    final messageStatus = MessageStatus.sent;

    String content = text;
    String? peerPhone;
    String? peerPubKey;
    bool encryptionSucceeded = false;

    if (!isGroup && !isBroadcast) {
      final parts = chatId.split('-');
      peerPhone = parts.firstWhere((p) => p != phone, orElse: () => parts.isNotEmpty ? parts[0] : '');
      final peerDoc = await _getUserDoc(peerPhone);
      peerPubKey = peerDoc.data()?['publicKey']?.toString();

      if (peerPubKey != null) {
        final privKey = await _privateKey();
        if (privKey != null) {
          try {
            final sharedSecret = const X25519().calculateSharedSecretSync(
              Key.fromBase64(privKey, false),
              Key.fromBase64(peerPubKey, true),
            ).toBase64();
            final encrypted = AESEncryptData.encryptAES(text, sharedSecret);
            if (encrypted != null && encrypted.isNotEmpty) {
              content = encrypted;
              encryptionSucceeded = true;
            }
          } catch (e) {
            print('Encryption failed: $e');
          }
        }
      }
    }

    Map<String, dynamic>? replySnapshot;
    if (repliedToId != null) {
      replySnapshot = {
        'id': repliedToId,
        'from': repliedToSenderName ?? '',
        'type': repliedToType?.index ?? 0,
        'content': repliedToText ?? '',
      };
    }

    final Map<String, dynamic> fsDoc = {
      'from': phone,
      'to': isGroup ? chatId : (peerPhone ?? ''),
      'timestamp': timestamp,
      'content': content,
      // Write type as string for Zulu_old compatibility (both string and int handled on read)
      'type': _typeToString(type),
      'sd': false, // hasSenderDeleted (Zulu_old key)
      'rd': false, // hasRecipientDeleted (Zulu_old key)
      // Sender name — write both fields for compatibility
      'sname': sender.name,
      'sendername': sender.name,
      'sendby': sender.name,
      'isReply': replySnapshot != null,
      'replyToMsgDoc': replySnapshot,
      'isForward': false,
      // Encryption flag — write both keys for compatibility (only if encryption succeeded)
      'lE': encryptionSucceeded,
      'latestEncrypted': encryptionSucceeded,
      'delivered': false,
      'seen': false,
      // Media and location fields (fixing missing fields)
      'mediaUrl': mediaUrl,
      'mediaSize': mediaSize,
      'mediaDuration': mediaDuration?.inSeconds,
      'fileName': fileName,
      'lat': latitude,
      'long': longitude,
      'isLiveLocation': isLiveLocation,
      'liveLocationUntil': liveLocationUntil?.millisecondsSinceEpoch,
      'contactName': contactName,
      'contactPhone': contactPhone,
    };

    if (isGroup) {
      await FirebaseFirestore.instance
          .collection('groups')
          .doc(chatId)
          .collection('groupChats')
          .doc("$timestamp--$phone")
          .set(fsDoc);

      await FirebaseFirestore.instance
          .collection('groups')
          .doc(chatId)
          .update({'latesttimestamp': timestamp});
    } else if (isBroadcast) {
      await FirebaseFirestore.instance
          .collection('broadcasts')
          .doc(chatId)
          .collection('broadcastChats')
          .doc("$timestamp--$phone")
          .set(fsDoc);

      await FirebaseFirestore.instance
          .collection('broadcasts')
          .doc(chatId)
          .update({'timestamplatest': timestamp});
    } else {
      // Direct message
      await FirebaseFirestore.instance
          .collection('messages')
          .doc(chatId)
          .collection(chatId)
          .doc(messageId)
          .set(fsDoc);

      // Create users chats relation accepted status
      await FirebaseFirestore.instance
          .collection('users')
          .doc(phone)
          .collection('chatsWith')
          .doc('chatsWith')
          .set({peerPhone!: 3}, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection('users')
          .doc(peerPhone)
          .collection('chatsWith')
          .doc('chatsWith')
          .set({phone: 3}, SetOptions(merge: true));
    }

    final message = MessageModel(
      id: messageId,
      senderId: phone,
      senderName: sender.name,
      text: text,
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp),
      type: type,
      status: messageStatus,
      mediaUrl: mediaUrl,
      mediaSize: mediaSize,
      mediaDuration: mediaDuration,
      fileName: fileName,
      latitude: latitude,
      longitude: longitude,
      isLiveLocation: isLiveLocation,
      liveLocationUntil: liveLocationUntil,
      contactName: contactName,
      contactPhone: contactPhone,
      repliedToId: repliedToId,
      repliedToText: repliedToText,
      repliedToSenderName: repliedToSenderName,
      repliedToType: repliedToType,
    );

    return message;
  }

  Future<void> markMessagesAsSeen(String chatId) async {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) return;

    try {
      final query = await FirebaseFirestore.instance
          .collection('messages')
          .doc(chatId)
          .collection(chatId)
          .where('to', isEqualTo: phone)
          .where('seen', isEqualTo: false)
          .get();

      if (query.docs.isEmpty) return;

      final batch = FirebaseFirestore.instance.batch();
      for (var doc in query.docs) {
        batch.update(doc.reference, {'seen': true});
      }
      await batch.commit();
    } catch (e) {
      print('Error marking messages as seen: $e');
    }
  }

  /// Converts a MessageType enum to its Zulu_old Firestore string representation.
  String _typeToString(MessageType type) {
    switch (type) {
      case MessageType.text:     return 'text';
      case MessageType.image:    return 'image';
      case MessageType.video:    return 'video';
      case MessageType.audio:    return 'audio';
      case MessageType.document: return 'document';
      case MessageType.location: return 'location';
      case MessageType.contact:  return 'contact';
    }
  }

  /// Resolves message type from Firestore data.
  /// Zulu_old stores type as a string ('text','image','audio','video','document','location','contact').
  /// Zulu_new stores type as an int index (MessageType.index).
  /// We handle BOTH formats here.
  MessageType _resolveMessageType(dynamic raw) {
    if (raw == null) return MessageType.text;
    if (raw is int) {
      return raw < MessageType.values.length ? MessageType.values[raw] : MessageType.text;
    }
    final s = raw.toString().toLowerCase().trim();
    switch (s) {
      case 'text':
      case '':
        return MessageType.text;
      case 'image':
        return MessageType.image;
      case 'video':
        return MessageType.video;
      case 'audio':
        return MessageType.audio;
      case 'doc':
      case 'document':
        return MessageType.document;
      case 'location':
        return MessageType.location;
      case 'contact':
        return MessageType.contact;
      default:
        // Check if it's a numeric string
        final idx = int.tryParse(s);
        if (idx != null && idx < MessageType.values.length) {
          return MessageType.values[idx];
        }
        return MessageType.text;
    }
  }

  MessageModel _messageFromFirestoreDoc(
    Map<String, dynamic> data,
    String id,
    String? privateKey,
    String? peerPublicKey, {
    bool isGroup = false,
    String? resolvedPeerPhone,
    String? preCalculatedSecret,
  }) {
    // Resolve message type first (string or int)
    final type = _resolveMessageType(data['type']);

    // Raw content from Firestore — may be encrypted for direct chats
    String rawContent = data['content']?.toString() ?? '';

    // Decrypt direct chat messages when E2EE keys are available
    final isEncrypted = data['latestEncrypted'] == true || data['lE'] == true;
    
    // Resolve keys from parameters or in-memory caches
    String? keyPub = peerPublicKey;
    if (keyPub == null && resolvedPeerPhone != null) {
      keyPub = _cachedPeerPubKeys[resolvedPeerPhone]
          ?? _cachedPeerPubKeys[resolvedPeerPhone.startsWith('+') ? resolvedPeerPhone.substring(1) : '+$resolvedPeerPhone'];
    }

    if (!isGroup && isEncrypted) {
      String? secret = preCalculatedSecret;
      
      if (secret == null) {
        // Fallback to calculation if not pre-calculated
        String? keyPriv = privateKey ?? _cachedPrivateKey;
        String? keyPub = peerPublicKey;
        if (keyPub == null && resolvedPeerPhone != null) {
          keyPub = _cachedPeerPubKeys[resolvedPeerPhone]
              ?? _cachedPeerPubKeys[resolvedPeerPhone.startsWith('+') ? resolvedPeerPhone.substring(1) : '+$resolvedPeerPhone'];
        }

        if (keyPriv != null && keyPub != null) {
          try {
            secret = const X25519().calculateSharedSecretSync(
              Key.fromBase64(keyPriv, false),
              Key.fromBase64(keyPub, true),
            ).toBase64();
          } catch (e) {
            print('E2EE: Derive secret failed for msg $id: $e');
          }
        }
      }

      if (secret != null) {
        try {
          final decrypted = AESEncryptData.decryptAES(rawContent, secret);
          if (decrypted != null && decrypted.isNotEmpty) {
            rawContent = decrypted;
          } else {
            // Detailed log for debugging
            final priv = privateKey ?? _cachedPrivateKey;
            final pub = peerPublicKey ?? (resolvedPeerPhone != null ? _cachedPeerPubKeys[resolvedPeerPhone] : null);
            print('E2EE: Decryption failed for msg $id — contentLen=${rawContent.length} secretLen=${secret.length}');
            print('DEBUG KEYS: peerPhone=$resolvedPeerPhone privPrefix=${priv?.substring(0, 5)} pubPrefix=${pub?.substring(0, 5)}');
          }
        } catch (e) {
          print('E2EE: Decryption exception for msg $id: $e');
        }
      }
    }

    // Parse timestamp — Zulu_old uses int millis; Firestore Timestamp also supported
    final timestampMillis = data['timestamp'] is int
        ? data['timestamp'] as int
        : (data['timestamp'] is Timestamp
            ? (data['timestamp'] as Timestamp).millisecondsSinceEpoch
            : DateTime.now().millisecondsSinceEpoch);

    // Media URL & extra parsing (Zulu_old: "url-BREAK-extra" convention)
    String? mediaUrl = data['mediaUrl']?.toString();
    Duration? mediaDuration;
    String? fileName;

    if (type != MessageType.text) {
      if (rawContent.contains('-BREAK-')) {
        final parts = rawContent.split('-BREAK-');
        mediaUrl = parts[0].isNotEmpty ? parts[0] : mediaUrl;
        if (parts.length > 1) {
          final extra = parts[1];
          if (type == MessageType.audio) {
            mediaDuration = Duration(seconds: int.tryParse(extra) ?? 0);
          } else if (type == MessageType.document) {
            fileName = extra;
          }
        }
      } else if (rawContent.isNotEmpty && mediaUrl == null) {
        // For Zulu_old media messages, content IS the URL
        mediaUrl = rawContent;
      }
    }

    // Message status — Zulu_old uses 'seen'/'delivered' booleans
    MessageStatus status = MessageStatus.sent;
    if (data['seen'] == true) {
      status = MessageStatus.read;
    } else if (data['delivered'] == true) {
      status = MessageStatus.received;
    }

    // Reply parsing
    String? repliedToId;
    String? repliedToText;
    String? repliedToSenderName;
    MessageType? repliedToType;

    if (data['isReply'] == true && data['replyToMsgDoc'] is Map) {
      final replyMap = data['replyToMsgDoc'] as Map;
      repliedToId = replyMap['id']?.toString();
      repliedToSenderName = replyMap['from']?.toString();
      repliedToType = _resolveMessageType(replyMap['type']);
      repliedToText = replyMap['content']?.toString();
    }

    // Sender name: Zulu_old uses 'sname', Zulu_new uses 'sendername', fallback to 'sendby'
    final senderName = data['sname']?.toString()
        ?? data['sendername']?.toString()
        ?? data['sendby']?.toString()
        ?? 'User';

    // Sender ID: 'from' field is phone number
    final senderId = data['from']?.toString() ?? 'unknown';

    return MessageModel(
      id: id,
      senderId: senderId,
      senderName: senderName,
      text: type == MessageType.text ? rawContent : '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestampMillis),
      type: type,
      status: status,
      mediaUrl: mediaUrl,
      mediaSize: data['mediaSize']?.toString(),
      mediaDuration: mediaDuration ?? (data['mediaDuration'] != null
          ? Duration(seconds: int.tryParse(data['mediaDuration'].toString()) ?? 0)
          : null),
      fileName: fileName ?? data['fileName']?.toString(),
      latitude: data['latitude'] is num ? (data['latitude'] as num).toDouble() : null,
      longitude: data['longitude'] is num ? (data['longitude'] as num).toDouble() : null,
      isLiveLocation: data['isLiveLocation'] == true,
      liveLocationUntil: data['liveLocationUntil'] is Timestamp
          ? (data['liveLocationUntil'] as Timestamp).toDate()
          : null,
      contactName: data['contactName']?.toString(),
      contactPhone: data['contactPhone']?.toString(),
      repliedToId: repliedToId,
      repliedToText: repliedToText,
      repliedToSenderName: repliedToSenderName,
      repliedToType: repliedToType,
      isForwarded: data['isForward'] == true,
    );
  }


  ChatModel createGroup(String name, List<UserModel> selectedContacts) {
    final groupId = 'group_${DateTime.now().millisecondsSinceEpoch}';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    _currentPhone().then((phone) {
      if (phone != null && phone.isNotEmpty) {
        final membersList = [phone, ...selectedContacts.map((c) => c.phoneNumber)];
        FirebaseFirestore.instance.collection('groups').doc(groupId).set({
          'name': name,
          'id': groupId,
          'createdby': phone,
          'createdon': timestamp,
          'memberslist': membersList,
          'adminlist': [phone],
          'latesttimestamp': timestamp,
          'type': 'Both User & Admin Messages Allowed',
          'istypingID': '',
        });

        // Send initial message
        FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .collection('groupChats')
            .doc('$timestamp--$phone')
            .set({
          'content': 'You created group "$name"',
          'isDeleted': false,
          'list': [],
          'timestamp': timestamp,
          'sendby': 'System',
          'type': MessageType.text.index,
          'name': name,
          'id': groupId,
          'sname': 'System',
          'isReply': false,
          'isForward': false,
        });
      }
    });

    final chat = ChatModel(
      id: groupId,
      name: name,
      members: [UserModel(id: 'self', name: 'Me', username: 'me', about: '', phoneNumber: ''), ...selectedContacts],
      isGroup: true,
      unreadCount: 0,
      lastMessage: MessageModel(
        id: 'msg_grp_init',
        senderId: 'self',
        senderName: 'System',
        text: 'You created group "$name"',
        timestamp: DateTime.now(),
        type: MessageType.text,
        status: MessageStatus.read,
      ),
    );

    database.upsertChat(chat);
    database.upsertMessages(chat.id, [chat.lastMessage!]);
    return chat;
  }

  ChatModel createBroadcast(String name, List<UserModel> selectedContacts) {
    final broadcastId = 'broadcast_${DateTime.now().millisecondsSinceEpoch}';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    _currentPhone().then((phone) {
      if (phone != null && phone.isNotEmpty) {
        final membersList = selectedContacts.map((c) => c.phoneNumber).toList();
        FirebaseFirestore.instance.collection('broadcasts').doc(broadcastId).set({
          'name': name,
          'id': broadcastId,
          'createdby': phone,
          'createdon': timestamp,
          'memberslist': membersList,
          'adminlist': [phone],
          'timestamplatest': timestamp,
          'blacklisted': false,
        });

        // Send initial message
        FirebaseFirestore.instance
            .collection('broadcasts')
            .doc(broadcastId)
            .collection('broadcastChats')
            .doc('$timestamp--$phone')
            .set({
          'content': 'You created a broadcast list with ${selectedContacts.length} recipients',
          'isDeleted': false,
          'list': [],
          'timestamp': timestamp,
          'sendby': 'System',
          'type': MessageType.text.index,
          'name': name,
          'id': broadcastId,
          'sname': 'System',
          'isReply': false,
          'isForward': false,
        });
      }
    });

    final chat = ChatModel(
      id: broadcastId,
      name: name,
      members: [UserModel(id: 'self', name: 'Me', username: 'me', about: '', phoneNumber: ''), ...selectedContacts],
      isBroadcast: true,
      unreadCount: 0,
      lastMessage: MessageModel(
        id: 'msg_bc_init',
        senderId: 'self',
        senderName: 'System',
        text: 'You created a broadcast list with ${selectedContacts.length} recipients',
        timestamp: DateTime.now(),
        type: MessageType.text,
        status: MessageStatus.sent,
      ),
    );

    database.upsertChat(chat);
    database.upsertMessages(chat.id, [chat.lastMessage!]);
    return chat;
  }

  Stream<List<CallLogModel>> getCallLogsStream() async* {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) {
      yield [];
      return;
    }

    yield* FirebaseFirestore.instance
        .collection('users')
        .doc(phone)
        .collection('callhistory')
        .orderBy('TIME', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      List<CallLogModel> logs = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final callerId = (data['caller_id'] ?? data['CALLERID'] ?? data['from'] ?? '').toString();
        final receiverId = (data['receiver_id'] ?? data['TARGET'] ?? '').toString();
        
        if (callerId.isEmpty && receiverId.isEmpty) continue;

        String peerPhone;
        bool isOutgoing;
        if (callerId == phone) {
          peerPhone = receiverId;
          isOutgoing = true;
        } else {
          peerPhone = callerId;
          isOutgoing = false;
        }

        // Fetch peer profile
        final peerDoc = await _getUserDoc(peerPhone);
        final peerData = peerDoc.exists ? peerDoc.data()! : {};
        
        final peerUser = UserModel(
          id: peerDoc.id,
          name: peerData['name'] ?? peerData['nickname'] ?? peerData['displayName'] ?? peerPhone,
          username: peerData['username'] ?? peerPhone,
          about: peerData['about'] ?? peerData['aboutMe'] ?? '',
          phoneNumber: peerData['phoneNumber'] ?? peerData['phone'] ?? peerPhone,
          avatarUrl: peerData['photoUrl'] ?? peerData['photoURL'] ?? peerData['avatarUrl'],
          isOnline: peerData['isOnline'] == true,
        );

        final rawTime = data['TIME'] ?? data['timeepoch'] ?? 0;
        final timestamp = rawTime is int ? rawTime : int.tryParse(rawTime.toString()) ?? 0;
        final time = timestamp == 0 ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(timestamp);

        final type = (data['TYPE'] ?? '').toString().toUpperCase();
        bool isMissed = type == 'MISSED';
        if (!isOutgoing && !isMissed && data['STARTED'] == null && data['ENDED'] == null) {
          // If no start/end time and not outgoing, might be missed (Zulu_old logic fallback)
        }

        logs.add(CallLogModel(
          id: doc.id,
          contact: peerUser,
          timestamp: time,
          isOutgoing: isOutgoing,
          isMissed: isMissed,
          isVideo: data['ISVIDEOCALL'] == true || data['isvideocall'] == true,
          duration: data['ENDED'] != null && data['STARTED'] != null
              ? _calculateDuration(data['STARTED'], data['ENDED'])
              : null,
        ));
      }
      return logs;
    });
  }

  Duration? _calculateDuration(dynamic started, dynamic ended) {
    DateTime? start = _toDateTime(started);
    DateTime? end = _toDateTime(ended);
    if (start != null && end != null) {
      return end.difference(start);
    }
    return null;
  }

  DateTime? _toDateTime(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is DateTime) return v;
    return null;
  }

  Future<void> saveCallLog({
    required String peerPhone,
    required bool isOutgoing,
    required bool isMissed,
    required bool isVideo,
    Duration? duration,
  }) async {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) return;

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final logData = {
      'CALLERID': isOutgoing ? phone : peerPhone,
      'TARGET': isOutgoing ? peerPhone : phone,
      'TIME': timestamp,
      'TYPE': isMissed ? 'MISSED' : (isOutgoing ? 'OUTGOING' : 'INCOMING'),
      'ISVIDEOCALL': isVideo,
      'STARTED': duration != null 
          ? DateTime.now().subtract(duration).millisecondsSinceEpoch 
          : timestamp,
      'ENDED': DateTime.now().millisecondsSinceEpoch,
    };

    // Save to current user's history
    await FirebaseFirestore.instance
        .collection('users')
        .doc(phone)
        .collection('callhistory')
        .doc(timestamp.toString())
        .set(logData);
        
    // Optionally save to peer's history if not outgoing (incoming/missed for them)
    // Zulu_old logic usually handles this on the other side or via cloud functions
  }

  Future<void> deleteCallLog(String logId) async {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(phone)
        .collection('callhistory')
        .doc(logId)
        .delete();
  }

  Future<void> clearCallLogs() async {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) return;

    final logs = await FirebaseFirestore.instance
        .collection('users')
        .doc(phone)
        .collection('callhistory')
        .get();

    final batch = FirebaseFirestore.instance.batch();
    for (var doc in logs.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> togglePinChat(String chatId) async {
    final phone = await _currentPhone();
    if (phone == null || phone.isEmpty) return;

    final userRef = FirebaseFirestore.instance.collection('users').doc(phone);
    final userDoc = await userRef.get();
    List<String> pinned = List<String>.from(userDoc.data()?['pinnedChats'] ?? []);

    if (pinned.contains(chatId)) {
      pinned.remove(chatId);
    } else {
      if (pinned.length >= 3) return; // Limit already enforced in UI/VM but extra safety here
      pinned.add(chatId);
    }

    await userRef.update({'pinnedChats': pinned});
  }

  void clearCache() {
    _cachedPrivateKey = null;
    _cachedPeerPubKeys.clear();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getUserDoc(String phone) async {
    // 1. Try direct doc access (Zulu_new format)
    var doc = await FirebaseFirestore.instance.collection('users').doc(phone).get();
    if (doc.exists) return doc;

    // 2. Try with/without '+' prefix
    final altPhone = phone.startsWith('+') ? phone.substring(1) : '+$phone';
    var altDoc = await FirebaseFirestore.instance.collection('users').doc(altPhone).get();
    if (altDoc.exists) return altDoc;

    // 3. Search by 'phoneNumber' field
    var query = await FirebaseFirestore.instance
        .collection('users')
        .where('phoneNumber', isEqualTo: phone)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) return query.docs.first;

    // 4. Search by 'phone' field (Zulu_old)
    query = await FirebaseFirestore.instance
        .collection('users')
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) return query.docs.first;

    // 5. Search by 'phonenumbervariants' array (Zulu_old)
    query = await FirebaseFirestore.instance
        .collection('users')
        .where('phonenumbervariants', arrayContains: phone)
        .limit(1)
        .get();
    if (query.docs.isNotEmpty) return query.docs.first;

    return doc; // Return the non-existing doc if all failed
  }
}

// Simple stream helper to merge multiple streams without RxDart
class StreamGroup {
  static Stream<T> merge<T>(Iterable<Stream<T>> streams) {
    final controller = StreamController<T>.broadcast();
    List<StreamSubscription<T>> subscriptions = [];

    void start() {
      for (final stream in streams) {
        subscriptions.add(stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: () {
            subscriptions.removeWhere((sub) => sub.isPaused); // Keep tracking done ones
            if (subscriptions.isEmpty) {
              controller.close();
            }
          },
        ));
      }
    }

    controller.onListen = start;
    controller.onCancel = () {
      for (final sub in subscriptions) {
        sub.cancel();
      }
    };

    return controller.stream;
  }
}
