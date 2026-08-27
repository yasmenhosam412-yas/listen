import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    NotificationService.markInboxAsRead();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    await NotificationService.syncSuggestionBroadcastsIntoInbox();
    final data = await NotificationService.getInboxNotifications();
    if (!mounted) return;
    setState(() {
      _notifications = data;
      _loading = false;
    });
  }

  // Future<void> _clearAll() async {
  //   await NotificationService.clearInboxNotifications();
  //   if (!mounted) return;
  //   setState(() => _notifications = []);
  // }

  String _formatTimestamp(dynamic rawTimestamp) {
    if (rawTimestamp is! int) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(AppTexts.allNotifications),
        surfaceTintColor: Colors.transparent,
        // actions: [
        //   if (_notifications.isNotEmpty)
        //     TextButton(
        //       onPressed: _clearAll,
        //       child: Text(
        //         AppTexts.clearAllNotifications,
        //         style: const TextStyle(color: AppColors.primary2),
        //       ),
        //     ),
        // ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary2),
            )
          : _notifications.isEmpty
          ? Center(
              child: Text(
                AppTexts.noNotificationsYet,
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemBuilder: (context, index) {
                  final item = _notifications[index];
                  final titleRaw = NotificationService.effectiveInboxTitle(
                    item,
                  );
                  final title = titleRaw.isEmpty
                      ? AppTexts.genericNotification
                      : titleRaw;
                  final body = NotificationService.effectiveInboxBody(item);
                  final kind = (item['kind'] ?? item['type'] ??
                          (item['data'] is Map
                              ? (item['data'] as Map)['kind'] ??
                                  (item['data'] as Map)['type']
                              : null))
                      ?.toString();
                  final isSuggestion = kind == 'listener_suggestion';
                  final timeLabel = _formatTimestamp(item['timestamp']);

                  return Material(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () {
                        final payload = NotificationService.payloadFromInboxRow(
                          item,
                        );
                        final episodeId =
                            payload['episodeId'] ?? payload['uuid'];
                        final podcastId =
                            payload['podcastId'] ?? payload['channelId'];
                        if ((episodeId == null ||
                                episodeId.toString().isEmpty) &&
                            (podcastId == null ||
                                podcastId.toString().isEmpty)) {
                          Toasts.displayToast(
                            AppTexts.selectSomethingToOpenFirst,
                          );
                          return;
                        }
                        NotificationService.navigateFromNotificationPayload(
                          payload,
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary2.withValues(
                                  alpha: 0.12,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isSuggestion
                                    ? Icons.campaign_rounded
                                    : Icons.notifications_active_rounded,
                                size: 18,
                                color: AppColors.primary2,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (body.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      body,
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.grey.shade700,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    timeLabel,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white54
                                          : Colors.grey.shade500,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemCount: _notifications.length,
              ),
            ),
    );
  }
}
