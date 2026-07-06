import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app_constants.dart';
import '../../../models/call_log_model.dart';
import '../../../viewmodels/call_viewmodel.dart';
import '../../../widgets/contact_avatar.dart';
import '../../../services/localization_service.dart';

class CallsTab extends ConsumerStatefulWidget {
  const CallsTab({super.key});

  @override
  ConsumerState<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends ConsumerState<CallsTab> {
  bool _showOnlyMissed = false;

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (msgDate == today) {
      return 'Today, ${DateFormat('hh:mm a').format(dateTime)}';
    } else if (msgDate == yesterday) {
      return 'Yesterday, ${DateFormat('hh:mm a').format(dateTime)}';
    } else {
      return DateFormat('dd MMM, hh:mm a').format(dateTime);
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.inMinutes < 1) {
      return '${duration.inSeconds}s';
    }
    return '${duration.inMinutes}m ${duration.inSeconds.remainder(60)}s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final callState = ref.watch(callProvider);
    final callNotifier = ref.read(callProvider.notifier);
    final localization = ref.watch(localizationProvider);

    List<CallLogModel> logs = callState.callLogs;
    if (_showOnlyMissed) {
      logs = logs.where((l) => l.isMissed).toList();
    }

    return Column(
      children: [
        // Filter tabs row (All / Missed)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _buildFilterButton(
                'All',
                !_showOnlyMissed,
                () => setState(() => _showOnlyMissed = false),
                isDark,
              ),
              const SizedBox(width: 8),
              _buildFilterButton(
                'Missed',
                _showOnlyMissed,
                () => setState(() => _showOnlyMissed = true),
                isDark,
              ),
            ],
          ),
        ),

        // Logs list
        Expanded(
          child: logs.isEmpty
              ? _buildEmptyState(localization, isDark)
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? zuluappCONTAINERboxColorDarkMode
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Dismissible(
                            key: Key(log.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: zuluappREDbuttonColor,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (direction) {
                              callNotifier.deleteCallLog(log.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Call log entry deleted'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            child: ListTile(
                              leading: ContactAvatar(
                                user: log.contact,
                                radius: 24,
                              ),
                              title: Text(
                                log.contact.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? zuluappWhite : zuluappBlack,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  _buildCallTypeIcon(log),
                                  const SizedBox(width: 6),
                                  Text(
                                    _formatDateTime(log.timestamp),
                                    style: TextStyle(
                                      color: zuluappGrey,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (log.duration != null) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      '(${_formatDuration(log.duration!)})',
                                      style: TextStyle(
                                        color: zuluappGrey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  log.isVideo ? Icons.videocam : Icons.phone,
                                  color: zuluappPRIMARYcolor,
                                ),
                                onPressed: () {
                                  callNotifier.startCall(
                                    log.contact,
                                    log.isVideo,
                                  );
                                  context.push('/call-active');
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterButton(
    String label,
    bool active,
    VoidCallback onTap,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? zuluappPRIMARYcolor
              : (isDark
                    ? zuluappCONTAINERboxColorDarkMode
                    : zuluappCONTAINERboxColorLightMode),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? Colors.transparent
                : (isDark ? Colors.white10 : Colors.black12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? Colors.white
                : (isDark ? zuluappWhite : zuluappBlack),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildCallTypeIcon(CallLogModel log) {
    if (log.isMissed) {
      return Icon(Icons.call_missed, size: 16, color: zuluappREDbuttonColor);
    } else if (log.isOutgoing) {
      return Icon(Icons.call_made, size: 16, color: zuluappGreenColor500);
    } else {
      return Icon(Icons.call_received, size: 16, color: zuluappGreenColor500);
    }
  }

  Widget _buildEmptyState(LocalizationService localization, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.phone_disabled_outlined,
              size: 80,
              color: zuluappSECONDARYolor.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              localization.translate('nocalls'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? zuluappWhite : zuluappBlack,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              localization.translate('allav'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: zuluappGrey),
            ),
          ],
        ),
      ),
    );
  }
}
