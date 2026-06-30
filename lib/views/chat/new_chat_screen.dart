import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zulucne/models/chat_model.dart';
import 'package:zulucne/models/message_model.dart';
import '../../app_constants.dart';
import '../../models/user_model.dart';
import '../../services/mock_data_service.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../widgets/contact_avatar.dart';
import '../../services/localization_service.dart';

class NewChatScreen extends ConsumerStatefulWidget {
  const NewChatScreen({super.key});

  @override
  ConsumerState<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends ConsumerState<NewChatScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final List<String> _alphabets = [];
  final Map<String, double> _letterOffsets = {};

  // Height definitions for scrolling math
  static const double _headerHeight = 40.0;
  static const double _tileHeight = 72.0;
  static const double _quickActionHeight = 56.0;

  @override
  void initState() {
    super.initState();
    _buildAlphabetOffsets();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _buildAlphabetOffsets() {
    _alphabets.clear();
    _letterOffsets.clear();

    // Sort contacts alphabetically
    final sorted = List<UserModel>.from(MockDataService.contacts)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    // Start with height of top quick actions
    double currentOffset = _quickActionHeight * 3 + 16.0; // 3 quick actions + paddings

    String? currentLetter;
    for (var contact in sorted) {
      if (_searchQuery.isNotEmpty && !contact.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        continue;
      }
      final letter = contact.name[0].toUpperCase();
      if (letter != currentLetter) {
        currentLetter = letter;
        _alphabets.add(letter);
        _letterOffsets[letter] = currentOffset;
        currentOffset += _headerHeight;
      }
      currentOffset += _tileHeight;
    }
  }

  void _scrollToLetter(String letter) {
    final offset = _letterOffsets[letter];
    if (offset != null) {
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      _buildAlphabetOffsets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);

    // Group contacts for rendering
    final sorted = List<UserModel>.from(MockDataService.contacts)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final List<dynamic> listItems = [];

    // Add quick actions
    listItems.add(_QuickAction(icon: Icons.group_add, label: 'New Group', onTap: () => context.push('/new-group')));
    listItems.add(_QuickAction(icon: Icons.person_add, label: 'New Contact', onTap: () {}));
    listItems.add(_QuickAction(icon: Icons.campaign, label: 'New Community/Broadcast', onTap: () => context.push('/new-broadcast')));

    String? currentLetter;
    for (var contact in sorted) {
      if (_searchQuery.isNotEmpty && !contact.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        continue;
      }
      final letter = contact.name[0].toUpperCase();
      if (letter != currentLetter) {
        currentLetter = letter;
        listItems.add(letter); // Add alphabet separator header
      }
      listItems.add(contact); // Add contact tile
    }

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: TextField(
          controller: _searchController,
          onChanged: _onSearch,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: localization.translate('searchcontact'),
            hintStyle: const TextStyle(color: Colors.white60),
            border: InputBorder.none,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Contacts List
          ListView.builder(
            controller: _scrollController,
            itemCount: listItems.length,
            itemBuilder: (context, index) {
              final item = listItems[index];

              if (item is _QuickAction) {
                return SizedBox(
                  height: _quickActionHeight,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: zuluappPRIMARYcolor.withOpacity(0.1),
                      child: Icon(item.icon, color: zuluappPRIMARYcolor),
                    ),
                    title: Text(
                      item.label,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? zuluappWhite : zuluappBlack,
                      ),
                    ),
                    onTap: item.onTap,
                  ),
                );
              }

              if (item is String) {
                return Container(
                  height: _headerHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: zuluappPRIMARYcolor,
                      fontSize: 14,
                    ),
                  ),
                );
              }

              if (item is UserModel) {
                return SizedBox(
                  height: _tileHeight,
                  child: ListTile(
                    leading: ContactAvatar(user: item, radius: 20),
                    title: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? zuluappWhite : zuluappBlack,
                      ),
                    ),
                    subtitle: Text(
                      item.about,
                      style: TextStyle(color: zuluappGrey, fontSize: 13),
                    ),
                    onTap: () {
                      // Navigate to or start conversation
                      final chatState = ref.read(chatProvider);
                      // Check if a chat already exists with this user
                      final existing = chatState.chats.firstWhere(
                        (c) => !c.isGroup && !c.isBroadcast && c.members.any((m) => m.id == item.id),
                        orElse: () => ChatModel(id: '', name: '', members: const []),
                      );

                      if (existing.id.isNotEmpty) {
                        context.pop();
                        context.push('/chat/${existing.id}');
                      } else {
                        // Create a mock chat
                        final newChatId = 'chat_${item.id}';
                        ref.read(chatProvider.notifier).sendMessage(chatId: newChatId, text: 'Say Hi! 👋', type: MessageType.text);
                        context.pop();
                        context.push('/chat/$newChatId');
                      }
                    },
                  ),
                );
              }

              return const SizedBox.shrink();
            },
          ),

          // Scrollbar index overlay on the right
          if (_alphabets.isNotEmpty)
            Positioned(
              right: 4,
              top: 40,
              bottom: 40,
              child: Align(
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.black26 : Colors.white24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _alphabets.map((letter) {
                      return GestureDetector(
                        onTap: () => _scrollToLetter(letter),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                          child: Text(
                            letter,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: zuluappPRIMARYcolor,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  _QuickAction({required this.icon, required this.label, required this.onTap});
}
