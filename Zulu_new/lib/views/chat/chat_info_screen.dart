import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../models/chat_model.dart';
import '../../models/user_model.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../widgets/contact_avatar.dart';
import '../../services/localization_service.dart';

class ChatInfoScreen extends ConsumerStatefulWidget {
  final String chatId;

  const ChatInfoScreen({super.key, required this.chatId});

  @override
  ConsumerState<ChatInfoScreen> createState() => _ChatInfoScreenState();
}

class _ChatInfoScreenState extends ConsumerState<ChatInfoScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _disappearingMessages = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatState = ref.watch(chatProvider);

    final ChatModel chat = chatState.chats.firstWhere(
      (c) => c.id == widget.chatId,
      orElse: () => ChatModel(id: widget.chatId, name: 'Chat Info', members: const []),
    );

    final otherMember = chat.members.isNotEmpty
        ? chat.members.firstWhere((m) => m.id != 'self', orElse: () => chat.members.first)
        : UserModel(
            id: chat.id,
            name: chat.name,
            username: chat.name.toLowerCase().replaceAll(' ', '_'),
            about: '',
            phoneNumber: '',
            avatarUrl: chat.avatarUrl,
          );
    final localization = ref.watch(localizationProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      body: CustomScrollView(
        slivers: [
          // Collapsible AppBar with Big Avatar
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(chat.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              background: Hero(
                tag: 'avatar_${chat.id}',
                child: chat.avatarUrl != null
                    ? Image.network(chat.avatarUrl!, fit: BoxFit.cover)
                    : Container(
                        color: zuluappPRIMARYcolor.withOpacity(0.2),
                        child: Icon(
                          chat.isGroup ? Icons.group : Icons.person,
                          size: 100,
                          color: zuluappPRIMARYcolor,
                        ),
                      ),
              ),
            ),
          ),

          // Details List
          SliverList(
            delegate: SliverChildListDelegate([
              // Phone & About Details
              if (!chat.isGroup) ...[
                _buildInfoTile('About', otherMember.about, Icons.info_outline, isDark),
                _buildInfoTile('Phone', otherMember.phoneNumber, Icons.phone_android, isDark),
              ] else ...[
                _buildInfoTile('Group Description', 'Created to discuss project layouts.', Icons.description_outlined, isDark),
              ],
              
              _buildInfoTile(
                'Encryption',
                localization.translate('encryptionshort'),
                Icons.lock_outline,
                isDark,
              ),

              const SizedBox(height: 12),

              // Action Options
              _buildOptionRow('Mute notifications', Icons.notifications_off_outlined, chat.isMuted ? 'Muted' : 'Off', isDark, () {
                ref.read(chatProvider.notifier).toggleMuteChat(chat.id);
              }),
              _buildOptionRow('Lock chat', Icons.lock_outline, chat.isLocked ? 'Locked' : 'Unlocked', isDark, () {
                ref.read(chatProvider.notifier).toggleLockChat(chat.id);
              }),
              _buildOptionRow(
                'Disappearing messages',
                Icons.history_toggle_off,
                _disappearingMessages ? '24 hours' : 'Off',
                isDark,
                () {
                  setState(() {
                    _disappearingMessages = !_disappearingMessages;
                  });
                },
              ),
              const SizedBox(height: 12),

              // Members List Section (if Group)
              if (chat.isGroup) _buildMembersList(chat, isDark),

              // Media Shared Section (Grid with TabView)
              _buildMediaSection(isDark),
              const SizedBox(height: 30),
            ]),
          )
        ],
      ),
    );
  }

  Widget _buildInfoTile(String label, String value, IconData icon, bool isDark) {
    return Container(
      color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, color: zuluappGrey),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: zuluappGrey)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? zuluappWhite : zuluappBlack,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildOptionRow(String title, IconData icon, String status, bool isDark, VoidCallback onTap) {
    return Container(
      color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: zuluappGrey),
          title: Text(
            title,
            style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack, fontWeight: FontWeight.bold),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(status, style: TextStyle(color: zuluappGrey, fontSize: 13)),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMembersList(ChatModel chat, bool isDark) {
    return Container(
      color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Members (${chat.members.length})',
                style: TextStyle(fontWeight: FontWeight.bold, color: zuluappPRIMARYcolor, fontSize: 15),
              ),
              TextButton.icon(
                icon: const Icon(Icons.link, size: 16),
                label: const Text('Invite via link', style: TextStyle(fontSize: 12)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied group link to clipboard!')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: chat.members.length,
            itemBuilder: (context, index) {
              final member = chat.members[index];
              final isAdmin = index == 1; // Arbitrary admin badge simulation

              return Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ContactAvatar(user: member, radius: 18),
                  title: Text(
                    member.name,
                    style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(member.about, style: TextStyle(color: zuluappGrey, fontSize: 12)),
                  trailing: isAdmin
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: zuluappPRIMARYcolor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: zuluappPRIMARYcolor, width: 0.5),
                          ),
                          child: Text(
                            'Admin',
                            style: TextStyle(color: zuluappPRIMARYcolor, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        )
                      : null,
                ),
              );
            },
          )
        ],
      ),
    );
  }

  Widget _buildMediaSection(bool isDark) {
    return Container(
      color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Media, links and docs',
            style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? zuluappWhite : zuluappBlack, fontSize: 15),
          ),
          const SizedBox(height: 12),
          TabBar(
            controller: _tabController,
            labelColor: zuluappPRIMARYcolor,
            unselectedLabelColor: zuluappGrey,
            indicatorColor: zuluappPRIMARYcolor,
            tabs: const [
              Tab(text: 'Media'),
              Tab(text: 'Docs'),
              Tab(text: 'Links'),
            ],
          ),
          SizedBox(
            height: 150,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Media grid tab
                GridView.builder(
                  padding: const EdgeInsets.only(top: 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    final urls = [
                      'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=150',
                      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150',
                      'https://images.unsplash.com/photo-1502082553048-f009c37129b9?w=150',
                    ];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(urls[index], fit: BoxFit.cover),
                    );
                  },
                ),
                // Docs list tab
                ListView(
                  padding: const EdgeInsets.only(top: 12),
                  children: [
                    _buildDocItem('Design_Spec.pdf', '1.2 MB'),
                    _buildDocItem('Requirements.docx', '340 KB'),
                  ],
                ),
                // Links list tab
                ListView(
                  padding: const EdgeInsets.only(top: 12),
                  children: [
                    _buildLinkItem('github.com/aamir_dev/zuluapp', 'https://github.com'),
                    _buildLinkItem('unsplash.com/photos', 'https://unsplash.com'),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDocItem(String name, String size) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.insert_drive_file, color: zuluappPRIMARYcolor),
      title: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      subtitle: Text(size, style: TextStyle(color: zuluappGrey, fontSize: 12)),
    );
  }

  Widget _buildLinkItem(String title, String url) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.link, color: zuluappPRIMARYcolor),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      subtitle: Text(url, style: TextStyle(color: zuluappGrey, fontSize: 12)),
    );
  }
}
