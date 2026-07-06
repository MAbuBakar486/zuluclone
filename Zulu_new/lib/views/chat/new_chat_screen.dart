import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    // Scroll listener for future pagination
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  // Filter contacts based on search
  List<UserModel> _getFilteredContacts() {
    if (_searchQuery.isEmpty) {
      return List<UserModel>.from(MockDataService.contacts)
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return MockDataService.contacts
        .where((c) => c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            c.phoneNumber.contains(_searchQuery))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  // Get contacts not yet on app (for invite section)
  List<UserModel> _getInviteContacts() {
    // In a real app, this would be device contacts not registered on the app
    // For demo, we'll create some mock invite candidates
    final joinedIds = MockDataService.contacts.map((c) => c.id).toSet();
    return MockDataService.contacts
        .where((c) => !joinedIds.contains(c.id) && !c.isOnline)
        .take(3)
        .toList();
  }

  String getChatId(String currentUserNo, String peerNo) {
    if ((int.tryParse(currentUserNo) ?? 0) >= (int.tryParse(peerNo) ?? 0)) {
      return '$currentUserNo-$peerNo';
    }
    return '$peerNo-$currentUserNo';
  }

  void _startChat(UserModel user) {
    final chatState = ref.read(chatProvider);
    final currentUserNo = FirebaseAuth.instance.currentUser?.phoneNumber ?? MockDataService.currentUser.phoneNumber;
    final computedChatId = getChatId(currentUserNo, user.phoneNumber);

    final existing = chatState.chats.firstWhere(
      (c) => c.id == computedChatId || (!c.isGroup && !c.isBroadcast && c.members.any((m) => m.id == user.id)),
      orElse: () => ChatModel(id: '', name: '', members: const []),
    );

    if (existing.id.isNotEmpty) {
      context.pop();
      context.push('/chat/${existing.id}');
    } else {
      ref.read(chatProvider.notifier).sendMessage(
            chatId: computedChatId,
            text: 'Say Hi! 👋',
            type: MessageType.text,
          );
      context.pop();
      context.push('/chat/$computedChatId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);
    final filteredContacts = _getFilteredContacts();
    final inviteContacts = _searchQuery.isEmpty ? _getInviteContacts() : [];

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: TextField(
          controller: _searchController,
          onChanged: _onSearch,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            hintText: 'Search contacts...',
            hintStyle: const TextStyle(color: Colors.white60),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          ),
        ),
        elevation: 0.4,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back, size: 24),
        ),
      ),
      body: filteredContacts.isEmpty && inviteContacts.isEmpty && _searchQuery.isEmpty
          ? _buildEmptyState(context, isDark, localization)
          : RefreshIndicator(
              onRefresh: () async {
                setState(() {});
              },
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.only(bottom: 15, top: 0),
                physics: const BouncingScrollPhysics(),
                children: [
                  // Quick Actions Section
                  _buildQuickActionTile(
                    context,
                    icon: Icons.share_rounded,
                    label: localization.translate('share'),
                    color: isDark,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Share functionality')),
                      );
                    },
                  ),
                  _buildQuickActionTile(
                    context,
                    icon: Icons.group,
                    label: localization.translate('creategroup'),
                    color: isDark,
                    onTap: () => context.push('/new-group'),
                  ),
                  _buildQuickActionTile(
                    context,
                    icon: Icons.person_add,
                    label: localization.translate('addnewcontact'),
                    color: isDark,
                    onTap: () {
                      final currentUser = FirebaseAuth.instance.currentUser;
                      final phoneNumber = currentUser?.phoneNumber ?? '+1234567890';
                      context.push('/add-unsaved-contact', extra: phoneNumber);
                    },
                  ),
                  _buildQuickActionTile(
                    context,
                    icon: Icons.campaign,
                    label: localization.translate('newbroadcast'),
                    color: isDark,
                    onTap: () => context.push('/new-broadcast'),
                  ),
                  const SizedBox(height: 14),

                  // Joined Contacts Section Header
                  if (filteredContacts.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
                      child: Text(
                        'Joined Contacts',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark ? zuluappWhite : zuluappBlack,
                        ),
                      ),
                    ),

                  // Joined Contacts List
                  ...filteredContacts.map((contact) {
                    return _buildContactTile(
                      context,
                      contact,
                      isDark,
                      onTap: () => _startChat(contact),
                    );
                  }).toList(),

                  // Invite Contacts Section
                  if (inviteContacts.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      child: Text(
                        'Invite',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark ? zuluappWhite : zuluappBlack,
                        ),
                      ),
                    ),
                    ...inviteContacts.map((contact) {
                      return _buildInviteContactTile(context, contact, isDark);
                    }).toList(),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    bool isDark,
    LocalizationService localization,
  ) {
    return Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'No contacts',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              color: zuluappGrey,
            ),
          ),
          const SizedBox(height: 40),
          IconButton(
            onPressed: () => setState(() {}),
            icon: Icon(
              Icons.refresh_rounded,
              size: 40,
              color: zuluappPRIMARYcolor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      tileColor: isDark ? zuluappCONTAINERboxColorDarkMode : zuluappCONTAINERboxColorLightMode,
      leading: CircleAvatar(
        backgroundColor: zuluappSECONDARYolor,
        radius: 25,
        child: Icon(icon, color: Colors.white),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isDark ? zuluappWhite : zuluappBlack,
          fontWeight: FontWeight.w600,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 11.0),
      onTap: onTap,
    );
  }

  Widget _buildContactTile(
    BuildContext context,
    UserModel contact,
    bool isDark, {
    required VoidCallback onTap,
  }) {
    return ListTile(
      tileColor: isDark ? zuluappCONTAINERboxColorDarkMode : zuluappCONTAINERboxColorLightMode,
      leading: ContactAvatar(user: contact, radius: 22),
      title: Text(
        contact.name,
        style: TextStyle(
          color: isDark ? zuluappWhite : zuluappBlack,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        contact.phoneNumber,
        style: TextStyle(color: zuluappGrey),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 0.0),
      onTap: onTap,
    );
  }

  Widget _buildInviteContactTile(
    BuildContext context,
    UserModel contact,
    bool isDark,
  ) {
    return Stack(
      children: [
        ListTile(
          tileColor: isDark ? zuluappCONTAINERboxColorDarkMode : zuluappCONTAINERboxColorLightMode,
          leading: CircleAvatar(
            backgroundColor: zuluappPRIMARYcolor,
            radius: 25,
            child: Text(
              contact.name[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          title: Text(
            contact.name,
            style: TextStyle(
              color: isDark ? zuluappWhite : zuluappBlack,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            contact.phoneNumber,
            style: TextStyle(color: zuluappGrey),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 0.0),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Invite ${contact.name}')),
            );
          },
        ),
        Positioned(
          right: 19,
          bottom: 19,
          child: InkWell(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invite ${contact.name}')),
              );
            },
            child: Icon(
              Icons.person_add_alt,
              color: zuluappPRIMARYcolor,
            ),
          ),
        ),
      ],
    );
  }
}
