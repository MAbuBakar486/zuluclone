import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../app_constants.dart';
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
  int _currentIndex = 0;
  bool _isSearching = false;
  final _searchController = TextEditingController();

  final List<Widget> _tabs = const [
    ChatsTab(),
    StatusTab(),
    CallsTab(),
    SettingsTab(),
  ];

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  @override
  void dispose() {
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
    if (_currentIndex == 0) {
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
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                decoration: const InputDecoration(
                  hintText: 'Search...',
                  hintStyle: TextStyle(color: Colors.white60),
                  border: InputBorder.none,
                ),
              )
            : Text(
                _currentIndex == 0
                    ? Appname
                    : _currentIndex == 1
                        ? 'Updates'
                        : _currentIndex == 2
                            ? 'Calls'
                            : 'Settings',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
        actions: [
          if (_isSearching)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: _stopSearching,
            )
          else ...[
            if (_currentIndex < 3) ...[
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: _startSearching,
              ),
              IconButton(
                icon: const Icon(Icons.camera_alt_outlined),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Camera Access simulation')),
                  );
                },
              ),
            ],
            // Overflow Menu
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
                if (_currentIndex == 1) {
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
          ]
        ],
      ),
      body: _tabs[_currentIndex],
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
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.circle_outlined),
            selectedIcon: Icon(Icons.donut_large),
            label: 'Updates',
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

    if (_currentIndex == 0) {
      return FloatingActionButton(
        onPressed: _showFabMenu,
        backgroundColor: zuluappPRIMARYcolor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.chat),
      );
    }

    if (_currentIndex == 1) {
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

    // Calls Tab
    return FloatingActionButton(
      onPressed: () {
        context.push('/new-chat'); // reuse contact picker for new calls
      },
      backgroundColor: zuluappPRIMARYcolor,
      foregroundColor: Colors.white,
      child: const Icon(Icons.add_call),
    );
  }
}
