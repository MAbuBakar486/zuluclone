import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:zulucne/models/chat_model.dart';
import 'package:zulucne/models/isar_models.dart';
import 'package:zulucne/models/message_model.dart';
import 'package:zulucne/services/chat_database_service.dart';
import 'package:zulucne/services/chat_repository.dart';
import 'package:zulucne/services/mock_data_service.dart';
import 'package:zulucne/viewmodels/chat_viewmodel.dart';

Isar _createTestIsar() {
  final tempDir = Directory.systemTemp.createTempSync('zulucne_test_isar');
  return Isar.openSync(
    [IsarChatSchema, IsarMessageSchema],
    directory: tempDir.path,
  );
}

// Simple mock for database service
class MockChatDatabaseService extends ChatDatabaseService {
  MockChatDatabaseService() : super(_createTestIsar());

  final List<ChatModel> _chats = MockDataService.getMockChats();
  final Map<String, List<MessageModel>> _messages = MockDataService.getMockMessages();

  @override
  List<ChatModel> get chats => _chats;

  @override
  List<MessageModel> getMessages(String chatId) => _messages[chatId] ?? [];

  @override
  void upsertChat(ChatModel chat) {
    final index = _chats.indexWhere((c) => c.id == chat.id);
    if (index >= 0) {
      _chats[index] = chat;
    } else {
      _chats.add(chat);
    }
  }

  @override
  void upsertMessages(String chatId, List<MessageModel> messages) {
    _messages[chatId] = messages;
  }
}

class MockChatRepository extends ChatRepository {
  MockChatRepository() : super(database: MockChatDatabaseService());

  @override
  List<ChatModel> getChats() => database.chats;

  @override
  Stream<List<ChatModel>> getChatsStream() async* {
    yield database.chats;
  }
}

void main() {
  group('ChatRepository', () {
    test('creates group and broadcast chats with the correct flags', () {
      final repository = ChatRepository(
        database: MockChatDatabaseService(),
      );

      final members = [MockDataService.contacts.first, MockDataService.contacts[1]];

      final group = repository.createGroup('Project Team', members);
      expect(group.isGroup, isTrue);
      expect(group.isBroadcast, isFalse);
      expect(group.members.length, members.length + 1);

      final broadcast = repository.createBroadcast('Weekly Updates', members);
      expect(broadcast.isBroadcast, isTrue);
      expect(broadcast.isGroup, isFalse);
      expect(repository.getChats().where((chat) => chat.id == broadcast.id).length, 1);
    });

    test('sends a message and updates conversation metadata', () async {
      final repository = ChatRepository(
        database: MockChatDatabaseService(),
      );

      final chat = repository.getChats().first;
      final sent = await repository.sendMessage(
        chatId: chat.id,
        text: 'Hello from the repository',
        type: MessageType.text,
        sender: MockDataService.currentUser,
      );

      expect(sent.text, 'Hello from the repository');
      expect(repository.getMessages(chat.id).last.id, sent.id);
      expect(repository.getChat(chat.id)!.lastMessage?.id, sent.id);
    });

    test('loads cached chats into state immediately for the home screen', () {
      final notifier = ChatNotifier(MockChatRepository());

      expect(notifier.state.chats, isNotEmpty);
      expect(notifier.state.isLoading, isFalse);

      notifier.dispose();
    });
  });
}
