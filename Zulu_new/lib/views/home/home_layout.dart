import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../app_constants.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../viewmodels/call_viewmodel.dart';
import '../../services/localization_service.dart';
import 'tabs/chats_tab.dart';
import 'tabs/status_tab.dart';
import 'tabs/calls_tab.dart';
import 'tabs/settings_tab.dart';

class HomeLayout extends ConsumerStatefulWidget {
  const HomeLayout({super.key});

  @override
  ConsumerState<HomeLayout> createState() => _HomeLayoutState();
}

class _HomeLayoutState extends ConsumerState<HomeLayout> {
  int _currentIndex = 1; // 0: Updates (Status), 1: Chats, 2: Calls, 3: Settings
  bool _isSearching = false;
  bool _showFilters = true;
  final _searchController = TextEditingController();
  StreamSubscription<String?>? _deviceSessionSub;
  bool _kickedOff = false; // guard so we only show the dialog once

  final List<Widget> _tabs = const [
    StatusTab(),
    ChatsTab(),
    CallsTab(),
    SettingsTab(),
  ];

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _startDeviceSessionWatch();
  }

  /// Subscribe to the user's Firestore `activeDeviceId` field.
  /// If another device logs in and changes it, sign out and show dialog.
  void _startDeviceSessionWatch() {
    final authNotifier = ref.read(authProvider.notifier);
    final phone = ref.read(authProvider).phoneNumber;
    if (phone.isEmpty) return;

    _deviceSessionSub = authNotifier.watchActiveDeviceId(phone).listen((remoteDeviceId) async {
      if (_kickedOff) return;
      final myId = authNotifier.myDeviceId;
      // myId is null until _onUserAuthenticated sets it; skip initial emit
      if (myId == null || remoteDeviceId == null) return;
      if (remoteDeviceId != myId) {
        _kickedOff = true;
        await _handleKickedOff(phone);
      }
    });
  }

  Future<void> _handleKickedOff(String phone) async {
    final authNotifier = ref.read(authProvider.notifier);
    // Sign out locally (don't clear Firestore – the new device owns it)
    await authNotifier.logout(phone: phone);

    if (!mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.phone_android, color: zuluappPRIMARYcolor),
              const SizedBox(width: 10),
              const Text('Logged out', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'Your account has been logged in on another device.\nYou have been signed out.',
            style: TextStyle(height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('OK', style: TextStyle(color: zuluappPRIMARYcolor, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );

    if (mounted) context.go('/phone');
  }

  @override
  void dispose() {
    _deviceSessionSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    try {
      await [
        Permission.camera,
        Permission.microphone,
        Permission.contacts,
        Permission.storage,
      ].request();
    } catch (e) {
      // Permission request ignored or blocked
    }
  }

  void _onSearchChanged(String query) {
    if (_currentIndex == 1) {
      ref.read(chatProvider.notifier).setSearchQuery(query);
    }
  }

  void _stopSearching() {
    setState(() {
      _isSearching = false;
      _searchController.clear();
    });
    ref.read(chatProvider.notifier).toggleSearchActive(false);
  }

  void _startSearching() {
    setState(() {
      _isSearching = true;
    });
    ref.read(chatProvider.notifier).toggleSearchActive(true);
  }

  void _showFabMenu() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Wrap(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Compose Message',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? zuluappWhite : zuluappBlack,
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.person_add_alt_1, color: zuluappPRIMARYcolor),
                  title: Text('New Chat', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/new-chat');
                  },
                ),
                ListTile(
                  leading: Icon(Icons.group_add_outlined, color: zuluappPRIMARYcolor),
                  title: Text('New Group', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/new-group');
                  },
                ),
                ListTile(
                  leading: Icon(Icons.campaign, color: zuluappPRIMARYcolor),
                  title: Text('New Broadcast', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/new-broadcast');
                  },
                ),
                ListTile(
                  leading: Icon(Icons.contacts, color: zuluappPRIMARYcolor),
                  title: Text('New Contact', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Compose New Contact Flow (Simulation)')),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _clearCallLog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.read(localizationProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
        title: Text(localization.translate('clearlog')),
        content: Text(localization.translate('clearloglong')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localization.translate('cancel'), style: TextStyle(color: zuluappGrey)),
          ),
          TextButton(
            onPressed: () {
              ref.read(callProvider.notifier).clearCallLogs();
              Navigator.pop(context);
            },
            child: Text(localization.translate('delete'), style: TextStyle(color: zuluappREDbuttonColor)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: _currentIndex == 1
            ? (isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode)
            : (isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode),
        foregroundColor: _currentIndex == 1
            ? (isDark ? Colors.white : Colors.black)
            : Colors.white,
        title: _currentIndex == 1
            ? Text(
                Appname,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color: isDark ? Colors.white : Colors.black,
                ),
              )
            : Text(
                _currentIndex == 0
                    ? 'Updates'
                    : _currentIndex == 2
                        ? 'Calls'
                        : 'Settings',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
        actions: _currentIndex == 1
            ? [
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Camera Access simulation')),
                    );
                  },
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: isDark ? Colors.white : Colors.black87,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _showFabMenu,
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                    child: Icon(
                      Icons.add,
                      color: isDark ? Colors.white : Colors.black87,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ]
            : _currentIndex == 3
                ? [] // No actions for Settings page
                : [
                if (_currentIndex < 3)
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: _startSearching,
                  ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'settings':
                        setState(() => _currentIndex = 3);
                        break;
                      case 'group':
                        context.push('/new-group');
                        break;
                      case 'broadcast':
                        context.push('/new-broadcast');
                        break;
                      case 'clearlog':
                        _clearCallLog();
                        break;
                    }
                  },
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) {
                    if (_currentIndex == 2) {
                      return [
                        const PopupMenuItem(value: 'clearlog', child: Text('Clear Call Log')),
                        const PopupMenuItem(value: 'settings', child: Text('Settings')),
                      ];
                    }
                    if (_currentIndex == 0) {
                      return [
                        const PopupMenuItem(value: 'privacy', child: Text('Status Privacy')),
                        const PopupMenuItem(value: 'settings', child: Text('Settings')),
                      ];
                    }
                    return [
                      const PopupMenuItem(value: 'group', child: Text('New Group')),
                      const PopupMenuItem(value: 'broadcast', child: Text('New Broadcast')),
                      const PopupMenuItem(value: 'devices', child: Text('Linked Devices')),
                      const PopupMenuItem(value: 'starred', child: Text('Starred Messages')),
                      const PopupMenuItem(value: 'settings', child: Text('Settings')),
                    ];
                  },
                ),
              ],
      ),
      body: _currentIndex == 1
          ? Column(
              children: [
                // Persistent Search Bar (Exclusive to Chats)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.06) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      )
                    ],
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, color: zuluappGrey, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          style: TextStyle(
                            color: isDark ? zuluappWhite : zuluappBlack,
                            fontSize: 15,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search',
                            hintStyle: TextStyle(
                              color: zuluappGrey.withOpacity(0.5),
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _showFilters = !_showFilters;
                          });
                        },
                        child: Icon(
                          Icons.filter_list,
                          color: _showFilters ? zuluappPRIMARYcolor : zuluappGrey,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showFilters)
                  const _HomeFiltersRow(),
                Expanded(child: _tabs[1]),
              ],
            )
          : _tabs[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          _stopSearching();
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
        indicatorColor: zuluappPRIMARYcolor.withOpacity(0.2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.circle_outlined),
            selectedIcon: Icon(Icons.donut_large),
            label: 'Updates',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.phone_outlined),
            selectedIcon: Icon(Icons.phone),
            label: 'Calls',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
      floatingActionButton: _buildFab(),
    );
  }

  Widget? _buildFab() {
    if (_currentIndex == 3) return null;

    if (_currentIndex == 1) {
      return FloatingActionButton(
        onPressed: _showFabMenu,
        backgroundColor: zuluappPRIMARYcolor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.chat),
      );
    }

    if (_currentIndex == 0) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'text_status_btn',
            onPressed: () {},
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? zuluappCONTAINERboxColorDarkMode
                : Colors.white,
            foregroundColor: zuluappPRIMARYcolor,
            child: const Icon(Icons.edit),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'camera_status_btn',
            onPressed: () {},
            backgroundColor: zuluappPRIMARYcolor,
            foregroundColor: Colors.white,
            child: const Icon(Icons.camera_alt),
          ),
        ],
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Calls Tab
    return FloatingActionButton(
      
      onPressed: () {
        context.push('/new-chat'); // reuse contact picker for new calls
      },
      backgroundColor: isDark ? const Color(0xff1d2931) : const Color(0xff3f4c5e),
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.add_call),
    );
  }
}

class _HomeFiltersRow extends ConsumerWidget {
  const _HomeFiltersRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatState = ref.watch(chatProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final localization = ref.watch(localizationProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _FilterChip(
            label: localization.translate('all').toUpperCase(),
            isActive: chatState.activeFilter == ChatFilter.all,
            onTap: () => chatNotifier.setFilter(ChatFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: localization.translate('onlyunread').toUpperCase(),
            isActive: chatState.activeFilter == ChatFilter.unread,
            onTap: () => chatNotifier.setFilter(ChatFilter.unread),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: localization.translate('recent_filter_chats').toUpperCase(),
            isActive: chatState.activeFilter == ChatFilter.chats,
            onTap: () => chatNotifier.setFilter(ChatFilter.chats),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: localization.translate('recent_filter_groups').toUpperCase(),
            isActive: chatState.activeFilter == ChatFilter.groups,
            onTap: () => chatNotifier.setFilter(ChatFilter.groups),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: localization.translate('recent_filter_broadcast').toUpperCase(),
            isActive: chatState.activeFilter == ChatFilter.broadcasts,
            onTap: () => chatNotifier.setFilter(ChatFilter.broadcasts),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? zuluappPRIMARYcolor
              : (isDark ? zuluappCONTAINERboxColorDarkMode : zuluappCONTAINERboxColorLightMode),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? Colors.transparent
                : (isDark ? Colors.white10 : Colors.black12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive
                ? Colors.white
                : (isDark ? zuluappWhite : zuluappBlack),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
