import '../models/user_model.dart';
import '../models/message_model.dart';
import '../models/chat_model.dart';
import '../models/call_log_model.dart';
import '../models/status_model.dart';

class MockDataService {
  // Current user (Self)
  static final UserModel currentUser = UserModel(
    id: 'self',
    name: 'Aamir',
    username: 'aamir_dev',
    about: 'Fluttering away! 🚀',
    phoneNumber: '+44 7911 123456',
    avatarUrl: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150',
  );

  // Contacts
  static final List<UserModel> contacts = [
    UserModel(
      id: 'alice',
      name: 'Alice Johnson',
      username: 'alice_j',
      about: 'At the gym 🏋️‍♀️',
      phoneNumber: '+44 7911 654321',
      avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
      isOnline: true,
    ),
    UserModel(
      id: 'bob',
      name: 'Bob Smith',
      username: 'bob_s',
      about: 'Busy at work 💼',
      phoneNumber: '+44 7911 987654',
      avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
      isOnline: false,
      lastSeen: DateTime.now().subtract(const Duration(minutes: 15)),
    ),
    UserModel(
      id: 'charlie',
      name: 'Charlie Brown',
      username: 'charlie_b',
      about: 'Hey there! I am using ZuluApp.',
      phoneNumber: '+44 7911 112233',
      avatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
      isOnline: true,
      isTyping: true,
    ),
    UserModel(
      id: 'daniel',
      name: 'Daniel Craig',
      username: 'james_bond',
      about: 'Shaken, not stirred 🍸',
      phoneNumber: '+44 7911 445566',
      avatarUrl: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=150',
      isOnline: false,
      lastSeen: DateTime.now().subtract(const Duration(hours: 3)),
    ),
    UserModel(
      id: 'edward',
      name: 'Edward Cullen',
      username: 'vamp_ed',
      about: 'Sleeping all day 🧛‍♂️',
      phoneNumber: '+44 7911 778899',
      avatarUrl: 'https://images.unsplash.com/photo-1522075469751-3a6694fb2f61?w=150',
      isOnline: false,
      lastSeen: DateTime.now().subtract(const Duration(days: 1)),
    ),
    UserModel(
      id: 'fiona',
      name: 'Fiona Gallagher',
      username: 'fiona_g',
      about: 'Family first ❤️',
      phoneNumber: '+44 7911 556677',
      avatarUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=150',
      isOnline: true,
    ),
    UserModel(
      id: 'hannah',
      name: 'Hannah Abbott',
      username: 'hannah_a',
      about: 'In the library 📚',
      phoneNumber: '+44 7911 889900',
      avatarUrl: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150',
      isOnline: true,
    ),
  ];

  // Helper to find contact
  static UserModel getContact(String id) {
    return contacts.firstWhere((c) => c.id == id, orElse: () => currentUser);
  }

  // Chats
  static List<ChatModel> getMockChats() {
    return [
      ChatModel(
        id: 'chat_alice',
        name: 'Alice Johnson',
        avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
        members: [currentUser, getContact('alice')],
        unreadCount: 2,
        isPinned: true,
        isMuted: true,
        muteUntil: DateTime.now().add(const Duration(hours: 8)),
        lastMessage: MessageModel(
          id: 'msg_alice_3',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'Are you free for a call tonight?',
          timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
          type: MessageType.text,
          status: MessageStatus.received,
        ),
      ),
      ChatModel(
        id: 'chat_charlie',
        name: 'Charlie Brown',
        avatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
        members: [currentUser, getContact('charlie')],
        unreadCount: 0,
        isPinned: true,
        lastMessage: MessageModel(
          id: 'msg_charlie_2',
          senderId: 'charlie',
          senderName: 'Charlie Brown',
          text: 'typing...',
          timestamp: DateTime.now().subtract(const Duration(seconds: 10)),
          type: MessageType.text,
          status: MessageStatus.received,
        ),
      ),
      ChatModel(
        id: 'chat_family',
        name: 'Family Group',
        avatarUrl: 'https://images.unsplash.com/photo-1581579438747-1dc8d17bbce4?w=150',
        members: [currentUser, getContact('alice'), getContact('bob'), getContact('fiona')],
        unreadCount: 1,
        isGroup: true,
        lastMessage: MessageModel(
          id: 'msg_family_4',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'What\'s for dinner?',
          timestamp: DateTime.now().subtract(const Duration(hours: 1)),
          type: MessageType.text,
          status: MessageStatus.received,
        ),
      ),
      ChatModel(
        id: 'chat_bob',
        name: 'Bob Smith',
        avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
        members: [currentUser, getContact('bob')],
        unreadCount: 0,
        lastMessage: MessageModel(
          id: 'msg_bob_2',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Sent the file. Let me know if you received it.',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
      ),
      ChatModel(
        id: 'chat_work_broadcast',
        name: 'Work Broadcast',
        avatarUrl: null,
        members: [currentUser, getContact('bob'), getContact('daniel'), getContact('hannah')],
        unreadCount: 0,
        isBroadcast: true,
        lastMessage: MessageModel(
          id: 'msg_broad_1',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Meeting starts in 10 minutes. Please join.',
          timestamp: DateTime.now().subtract(const Duration(hours: 4)),
          type: MessageType.text,
          status: MessageStatus.sent,
        ),
      ),
      ChatModel(
        id: 'chat_fiona',
        name: 'Fiona Gallagher',
        avatarUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=150',
        members: [currentUser, getContact('fiona')],
        unreadCount: 0,
        isLocked: true,
        lastMessage: MessageModel(
          id: 'msg_fiona_1',
          senderId: 'fiona',
          senderName: 'Fiona Gallagher',
          text: '🔒 Chat Locked',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
      ),
    ];
  }

  // Messages per Chat
  static Map<String, List<MessageModel>> getMockMessages() {
    final now = DateTime.now();
    return {
      'chat_alice': [
        MessageModel(
          id: 'alice_1',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'Hi Aamir, did you finish the Flutter task?',
          timestamp: now.subtract(const Duration(hours: 5)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'self_alice_1',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Yes! Almost done. I am wrapping up the UI tests.',
          timestamp: now.subtract(const Duration(hours: 4, minutes: 50)),
          type: MessageType.text,
          status: MessageStatus.read,
          repliedToId: 'alice_1',
          repliedToText: 'Hi Aamir, did you finish the Flutter task?',
          repliedToSenderName: 'Alice Johnson',
          repliedToType: MessageType.text,
        ),
        MessageModel(
          id: 'alice_2',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'Awesome, here is the design doc for references.',
          timestamp: now.subtract(const Duration(hours: 4, minutes: 30)),
          type: MessageType.document,
          fileName: 'ZuluApp_Design_Spec.pdf',
          mediaSize: '4.2 MB',
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'self_alice_2',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Great, downloading now. Let\'s discuss in our next sync.',
          timestamp: now.subtract(const Duration(hours: 4)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'alice_3',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'Sure, here is my location if you want to meet up.',
          timestamp: now.subtract(const Duration(minutes: 10)),
          type: MessageType.location,
          latitude: 51.5074,
          longitude: -0.1278,
          status: MessageStatus.received,
        ),
        MessageModel(
          id: 'alice_4',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'Are you free for a call tonight?',
          timestamp: now.subtract(const Duration(minutes: 5)),
          type: MessageType.text,
          status: MessageStatus.received,
        ),
      ],
      'chat_charlie': [
        MessageModel(
          id: 'charlie_1',
          senderId: 'charlie',
          senderName: 'Charlie Brown',
          text: 'Hey! Look at this code snippet I wrote.',
          timestamp: now.subtract(const Duration(hours: 2)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'charlie_2',
          senderId: 'charlie',
          senderName: 'Charlie Brown',
          text: '🎙️ Voice note',
          timestamp: now.subtract(const Duration(hours: 1)),
          type: MessageType.audio,
          mediaDuration: const Duration(seconds: 45),
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'self_charlie_1',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Nice! The waveform looks really good.',
          timestamp: now.subtract(const Duration(minutes: 30)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
      ],
      'chat_family': [
        MessageModel(
          id: 'fam_1',
          senderId: 'bob',
          senderName: 'Bob Smith',
          text: 'Hey guys, when are we meeting?',
          timestamp: now.subtract(const Duration(hours: 10)),
          type: MessageType.text,
        ),
        MessageModel(
          id: 'fam_2',
          senderId: 'fiona',
          senderName: 'Fiona Gallagher',
          text: 'I\'ll be there around 6 PM.',
          timestamp: now.subtract(const Duration(hours: 9)),
          type: MessageType.text,
        ),
        MessageModel(
          id: 'fam_3',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Count me in! I\'ll bring the snacks.',
          timestamp: now.subtract(const Duration(hours: 8)),
          type: MessageType.text,
        ),
        MessageModel(
          id: 'fam_4',
          senderId: 'alice',
          senderName: 'Alice Johnson',
          text: 'What\'s for dinner?',
          timestamp: now.subtract(const Duration(hours: 1)),
          type: MessageType.text,
        ),
      ],
      'chat_bob': [
        MessageModel(
          id: 'bob_1',
          senderId: 'bob',
          senderName: 'Bob Smith',
          text: 'Can you send me the team picture from yesterday?',
          timestamp: now.subtract(const Duration(hours: 6)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'self_bob_1',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Here it is!',
          timestamp: now.subtract(const Duration(hours: 5)),
          type: MessageType.image,
          mediaUrl: 'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=500',
          status: MessageStatus.read,
        ),
        MessageModel(
          id: 'self_bob_2',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Sent the file. Let me know if you received it.',
          timestamp: now.subtract(const Duration(hours: 2)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
      ],
      'chat_work_broadcast': [
        MessageModel(
          id: 'broad_1',
          senderId: 'self',
          senderName: 'Aamir',
          text: 'Meeting starts in 10 minutes. Please join.',
          timestamp: now.subtract(const Duration(hours: 4)),
          type: MessageType.text,
          status: MessageStatus.sent,
        ),
      ],
      'chat_fiona': [
        MessageModel(
          id: 'fiona_1',
          senderId: 'fiona',
          senderName: 'Fiona Gallagher',
          text: 'Hey! This is a locked chat.',
          timestamp: now.subtract(const Duration(days: 1)),
          type: MessageType.text,
          status: MessageStatus.read,
        ),
      ],
    };
  }

  // Call Logs
  static List<CallLogModel> getMockCallLogs() {
    final now = DateTime.now();
    return [
      CallLogModel(
        id: 'call_1',
        contact: getContact('alice'),
        timestamp: now.subtract(const Duration(minutes: 25)),
        isOutgoing: false,
        isMissed: false,
        isVideo: false,
        duration: const Duration(minutes: 3, seconds: 42),
      ),
      CallLogModel(
        id: 'call_2',
        contact: getContact('bob'),
        timestamp: now.subtract(const Duration(hours: 2)),
        isOutgoing: false,
        isMissed: true,
        isVideo: true,
      ),
      CallLogModel(
        id: 'call_3',
        contact: getContact('charlie'),
        timestamp: now.subtract(const Duration(days: 1)),
        isOutgoing: true,
        isMissed: false,
        isVideo: true,
        duration: const Duration(minutes: 15, seconds: 10),
      ),
      CallLogModel(
        id: 'call_4',
        contact: getContact('daniel'),
        timestamp: now.subtract(const Duration(days: 3)),
        isOutgoing: false,
        isMissed: false,
        isVideo: false,
        duration: const Duration(minutes: 8, seconds: 5),
      ),
    ];
  }

  // Status Stories
  static List<UserStatusModel> getMockStatus() {
    final now = DateTime.now();
    return [
      UserStatusModel(
        id: 'status_alice',
        user: getContact('alice'),
        lastUpdated: now.subtract(const Duration(minutes: 45)),
        statuses: [
          StatusItemModel(
            id: 'alice_s1',
            mediaUrl: 'https://images.unsplash.com/photo-1502082553048-f009c37129b9?w=500',
            text: 'Beautiful morning! 🌳☀️',
            timestamp: now.subtract(const Duration(hours: 2)),
            isViewed: false,
          ),
          StatusItemModel(
            id: 'alice_s2',
            text: 'Working out is life! 🏋️‍♀️🦾',
            timestamp: now.subtract(const Duration(minutes: 45)),
            backgroundColorCode: 0xFF9C27B0, // Purple
            isViewed: false,
          ),
        ],
      ),
      UserStatusModel(
        id: 'status_bob',
        user: getContact('bob'),
        lastUpdated: now.subtract(const Duration(hours: 1, minutes: 30)),
        statuses: [
          StatusItemModel(
            id: 'bob_s1',
            mediaUrl: 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?w=500',
            text: 'Coding all day. 💻⌨️',
            timestamp: now.subtract(const Duration(hours: 1, minutes: 30)),
            isViewed: false,
          ),
        ],
      ),
      UserStatusModel(
        id: 'status_charlie',
        user: getContact('charlie'),
        lastUpdated: now.subtract(const Duration(hours: 4)),
        statuses: [
          StatusItemModel(
            id: 'charlie_s1',
            text: 'Hey ZuluApp users! 🚀 Let\'s build something beautiful.',
            timestamp: now.subtract(const Duration(hours: 4)),
            backgroundColorCode: 0xFF009688, // Teal
            isViewed: true,
          ),
        ],
      ),
    ];
  }
}
