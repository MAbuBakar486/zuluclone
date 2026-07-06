import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app_constants.dart';
import '../../../models/status_model.dart';
import '../../../viewmodels/status_viewmodel.dart';
import '../../../widgets/status_ring.dart';
import '../../../widgets/contact_avatar.dart';
import '../../../services/localization_service.dart';

class StatusTab extends ConsumerWidget {
  const StatusTab({super.key});

  String _formatTime(DateTime time) {
    return DateFormat('hh:mm a').format(time);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusState = ref.watch(statusProvider);
    final statusNotifier = ref.read(statusProvider.notifier);
    final recent = statusNotifier.recentUpdates;
    final viewed = statusNotifier.viewedUpdates;
    final myStatuses = statusState.myStatus?.statuses ?? [];

    return ListView(
      children: [
        // My Status Row
        ListTile(
          onTap: () {
            if (myStatuses.isNotEmpty) {
              // Open own status viewer
              context.push('/status-view', extra: statusState.myStatus);
            } else {
              _showAddStatusDialog(context, statusNotifier, isDark);
            }
          },
          leading: StatusRing(
            statusCount: myStatuses.length,
            viewedStatuses: myStatuses.map((s) => s.isViewed).toList(),
            child: Stack(
              children: [
                ContactAvatar(user: statusState.myStatus!.user, radius: 24),
                if (myStatuses.isEmpty)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: zuluappPRIMARYcolor,
                      child: const Icon(Icons.add, size: 14, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          title: Text(
            'My Status',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? zuluappWhite : zuluappBlack,
            ),
          ),
          subtitle: Text(
            myStatuses.isEmpty ? 'Tap to add status update' : 'Today, ${_formatTime(statusState.myStatus!.lastUpdated)}',
            style: TextStyle(color: zuluappGrey),
          ),
          trailing: IconButton(
            icon: Icon(Icons.camera_alt, color: zuluappPRIMARYcolor),
            onPressed: () => _showAddStatusDialog(context, statusNotifier, isDark),
          ),
        ),

        // Recent Updates Section
        if (recent.isNotEmpty) ...[
          _buildSectionHeader('Recent updates', isDark),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recent.length,
            itemBuilder: (context, index) {
              final userStatus = recent[index];
              return _buildStatusTile(context, userStatus, isDark);
            },
          ),
        ],

        // Viewed Updates Section
        if (viewed.isNotEmpty) ...[
          _buildSectionHeader('Viewed updates', isDark),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: viewed.length,
            itemBuilder: (context, index) {
              final userStatus = viewed[index];
              return _buildStatusTile(context, userStatus, isDark);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: zuluappGrey,
        ),
      ),
    );
  }

  Widget _buildStatusTile(BuildContext context, UserStatusModel userStatus, bool isDark) {
    return ListTile(
      onTap: () {
        context.push('/status-view', extra: userStatus);
      },
      leading: StatusRing(
        statusCount: userStatus.statuses.length,
        viewedStatuses: userStatus.statuses.map((s) => s.isViewed).toList(),
        child: ContactAvatar(user: userStatus.user, radius: 24),
      ),
      title: Text(
        userStatus.user.name,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isDark ? zuluappWhite : zuluappBlack,
        ),
      ),
      subtitle: Text(
        'Today, ${_formatTime(userStatus.lastUpdated)}',
        style: TextStyle(color: zuluappGrey),
      ),
    );
  }

  void _showAddStatusDialog(BuildContext context, StatusNotifier statusNotifier, bool isDark) {
    final textController = TextEditingController();
    int chosenColor = 0xFF009688; // Default Teal color

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
              title: Text('New Text Status', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: textController,
                    style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                    decoration: InputDecoration(
                      hintText: 'Type status...',
                      hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappGrey)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappPRIMARYcolor)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Background color options row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _colorPickerButton(0xFF009688, chosenColor, (color) => setState(() => chosenColor = color)),
                      _colorPickerButton(0xFF9C27B0, chosenColor, (color) => setState(() => chosenColor = color)),
                      _colorPickerButton(0xFFE91E63, chosenColor, (color) => setState(() => chosenColor = color)),
                      _colorPickerButton(0xFF2196F3, chosenColor, (color) => setState(() => chosenColor = color)),
                    ],
                  )
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel', style: TextStyle(color: zuluappGrey)),
                ),
                TextButton(
                  onPressed: () {
                    if (textController.text.trim().isNotEmpty) {
                      statusNotifier.addTextStatus(textController.text, chosenColor);
                      Navigator.pop(context);
                    }
                  },
                  child: Text('Post', style: TextStyle(color: zuluappPRIMARYcolor, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _colorPickerButton(int colorCode, int activeColorCode, ValueChanged<int> onSelect) {
    final active = colorCode == activeColorCode;
    return GestureDetector(
      onTap: () => onSelect(colorCode),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Color(colorCode),
          shape: BoxShape.circle,
          border: active ? Border.all(color: Colors.white, width: 3) : null,
        ),
      ),
    );
  }
}
