import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/listener_cheers_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;
  bool _newestFirst = true;
  int _loadGen = 0;

  @override
  void initState() {
    super.initState();
    NotificationService.markInboxAsRead();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final gen = ++_loadGen;
    await NotificationService.syncSuggestionBroadcastsIntoInbox();
    await ListenerCheersStore.syncIncomingIntoInbox();
    final data = await NotificationService.getInboxNotifications();
    if (!mounted || gen != _loadGen) return;
    setState(() {
      _notifications = data;
      _loading = false;
    });
  }

  String _kindOf(Map<String, dynamic> item) {
    final nested = item['data'];
    final fromData = nested is Map
        ? (nested['kind'] ?? nested['type'] ?? nested['contentType'])
        : null;
    return (item['kind'] ?? item['type'] ?? item['contentType'] ?? fromData)
            ?.toString()
            .trim()
            .toLowerCase() ??
        '';
  }

  bool _isArticle(Map<String, dynamic> item) {
    final nested = item['data'];
    final contentType =
        (item['contentType'] ?? (nested is Map ? nested['contentType'] : null))
            ?.toString()
            .trim()
            .toLowerCase();
    final articleId =
        (item['articleId'] ?? (nested is Map ? nested['articleId'] : null))
            ?.toString()
            .trim() ??
        '';
    return contentType == 'article' || articleId.isNotEmpty;
  }

  _NoticeStyle _styleFor(Map<String, dynamic> item) {
    final kind = _kindOf(item);
    if (_isArticle(item)) {
      if (kind == 'like') {
        return _NoticeStyle(
          icon: Icons.favorite_rounded,
          accent: AppColors.redBlood,
          label: AppTexts.notificationKindLike,
        );
      }
      if (kind == 'comment') {
        return _NoticeStyle(
          icon: Icons.chat_bubble_rounded,
          accent: AppColors.primary2,
          label: AppTexts.notificationKindComment,
        );
      }
      if (kind == 'reply') {
        return _NoticeStyle(
          icon: Icons.reply_rounded,
          accent: AppColors.primary,
          label: AppTexts.notificationKindReply,
        );
      }
      return _NoticeStyle(
        icon: Icons.menu_book_rounded,
        accent: HomePageTheme.inkPrimary,
        label: AppTexts.notificationKindArticle,
      );
    }
    switch (kind) {
      case 'like':
        return _NoticeStyle(
          icon: Icons.favorite_rounded,
          accent: AppColors.redBlood,
          label: AppTexts.notificationKindLike,
        );
      case 'comment':
        return _NoticeStyle(
          icon: Icons.chat_bubble_rounded,
          accent: AppColors.primary2,
          label: AppTexts.notificationKindComment,
        );
      case 'reply':
        return _NoticeStyle(
          icon: Icons.reply_rounded,
          accent: AppColors.primary,
          label: AppTexts.notificationKindReply,
        );
      case 'listener_suggestion':
        return _NoticeStyle(
          icon: Icons.campaign_rounded,
          accent: AppColors.primary2,
          label: AppTexts.notificationKindSuggestion,
        );
      case 'new_episode':
        return _NoticeStyle(
          icon: Icons.podcasts_rounded,
          accent: AppColors.primary,
          label: AppTexts.notificationKindEpisode,
        );
      case 'challenge_invite':
      case 'challenge_accepted':
      case 'challenge_declined':
      case 'challenge_cancelled':
      case 'challenge_completed':
        return _NoticeStyle(
          icon: Icons.sports_kabaddi_rounded,
          accent: const Color(0xFFE85D04),
          label: AppTexts.notificationKindChallenge,
        );
      case 'listener_cheer':
      case 'listener_cheer_congrats':
      case 'listener_cheer_support':
      case 'listener_cheer_fire':
      case 'listener_cheer_keepGoing':
        return _NoticeStyle(
          icon: Icons.favorite_rounded,
          accent: const Color(0xFFE53935),
          label: AppTexts.notificationKindCheer,
        );
      case 'listening_club':
      case 'club_invite':
        return _NoticeStyle(
          icon: Icons.groups_rounded,
          accent: const Color(0xFF7B2CBF),
          label: AppTexts.notificationKindClub,
        );
      case 'channel_follow':
        return _NoticeStyle(
          icon: Icons.person_add_alt_1_rounded,
          accent: const Color(0xFF0D9488),
          label: AppTexts.notificationKindFollow,
        );
      default:
        return _NoticeStyle(
          icon: Icons.notifications_rounded,
          accent: HomePageTheme.inkPrimary,
          label: AppTexts.genericNotification,
        );
    }
  }

  String _formatTimestamp(dynamic rawTimestamp) {
    if (rawTimestamp is! int) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return AppTexts.notificationJustNow;
    if (diff.inMinutes < 60) {
      return AppTexts.notificationMinutesAgo(diff.inMinutes);
    }
    if (diff.inHours < 24 && date.day == now.day) {
      return AppTexts.notificationHoursAgo(diff.inHours);
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      return AppTexts.yesterday;
    }
    return DateFormat.MMMd(
      Localizations.localeOf(context).toString(),
    ).add_jm().format(date);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<Map<String, dynamic>> get _sorted {
    final copy = List<Map<String, dynamic>>.from(_notifications);
    copy.sort((a, b) {
      final at = a['timestamp'] is int ? a['timestamp'] as int : 0;
      final bt = b['timestamp'] is int ? b['timestamp'] as int : 0;
      return _newestFirst ? bt.compareTo(at) : at.compareTo(bt);
    });
    return copy;
  }

  List<_DayGroup> get _groups {
    final groups = <_DayGroup>[];
    for (final item in _sorted) {
      final raw = item['timestamp'];
      final date = raw is int ? DateTime.fromMillisecondsSinceEpoch(raw) : null;
      final key = date == null
          ? 'unknown'
          : '${date.year}-${date.month}-${date.day}';
      if (groups.isEmpty || groups.last.key != key) {
        groups.add(_DayGroup(key: key, date: date, items: [item]));
      } else {
        groups.last.items.add(item);
      }
    }
    return groups;
  }

  String _dayLabel(DateTime? date) {
    if (date == null) return AppTexts.notificationsEarlier;
    final now = DateTime.now();
    if (_sameDay(date, now)) return AppTexts.notificationsToday;
    final yesterday = now.subtract(const Duration(days: 1));
    if (_sameDay(date, yesterday)) return AppTexts.yesterday;
    return DateFormat.yMMMEd(
      Localizations.localeOf(context).toString(),
    ).format(date);
  }

  Future<void> _confirmClear() async {
    if (_notifications.isEmpty || _loading) return;
    HapticFeedback.selectionClick();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HomePageTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppTexts.clearAllNotifications,
          style: TextStyle(color: HomePageTheme.inkPrimary),
        ),
        content: Text(
          AppTexts.clearNotificationsConfirm,
          style: TextStyle(color: HomePageTheme.inkMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: HomePageTheme.inkPrimary,
              foregroundColor: HomePageTheme.canvas,
            ),
            child: Text(AppTexts.yes),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _loadGen++;
    await NotificationService.clearInboxNotifications();
    if (!mounted) return;
    setState(() => _notifications = []);
  }

  void _openItem(Map<String, dynamic> item) {
    final payload = NotificationService.payloadFromInboxRow(item);
    final kind = _kindOf(item);
    if (kind.startsWith('listener_cheer')) {
      return;
    }
    final clubId = payload['clubId'];
    if (kind == 'listening_club' ||
        kind == 'club_invite' ||
        (clubId != null && clubId.toString().isNotEmpty)) {
      NotificationService.navigateFromNotificationPayload(payload);
      return;
    }
    final challengeId = payload['challengeId'];
    if (kind.startsWith('challenge') ||
        (challengeId != null &&
            challengeId.toString().isNotEmpty &&
            !kind.startsWith('listener_cheer'))) {
      NotificationService.navigateFromNotificationPayload(payload);
      return;
    }
    final episodeId = payload['episodeId'] ?? payload['uuid'];
    final podcastId = payload['podcastId'] ?? payload['channelId'];
    final articleId = payload['articleId'];
    if ((episodeId == null || episodeId.toString().isEmpty) &&
        (podcastId == null || podcastId.toString().isEmpty) &&
        (articleId == null || articleId.toString().isEmpty)) {
      Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
      return;
    }
    NotificationService.navigateFromNotificationPayload(payload);
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Material(
                      color: HomePageTheme.surface,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppTexts.allNotifications,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _loading
                                ? AppTexts.pleaseWait
                                : AppTexts.notificationsInboxHint(
                                    _notifications.length,
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ClearButton(
                      enabled: !_loading && _notifications.isNotEmpty,
                      onTap: _confirmClear,
                    ),
                  ],
                ),
              ),
              if (!_loading && _notifications.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: _DateOrderBar(
                    newestFirst: _newestFirst,
                    onChanged: (newest) {
                      HapticFeedback.selectionClick();
                      setState(() => _newestFirst = newest);
                    },
                  ),
                ),
              Expanded(
                child: _loading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: HomePageTheme.inkPrimary,
                        ),
                      )
                    : _notifications.isEmpty
                    ? const _EmptyInbox()
                    : RefreshIndicator(
                        color: HomePageTheme.inkPrimary,
                        backgroundColor: HomePageTheme.surface,
                        onRefresh: _loadNotifications,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          children: [
                            for (var i = 0; i < groups.length; i++) ...[
                              if (i > 0) const SizedBox(height: 18),
                              _DaySection(
                                label: _dayLabel(groups[i].date),
                                count: groups[i].items.length,
                                children: [
                                  for (
                                    var j = 0;
                                    j < groups[i].items.length;
                                    j++
                                  ) ...[
                                    if (j > 0)
                                      Divider(
                                        height: 1,
                                        indent: 68,
                                        color: HomePageTheme.hairline,
                                      ),
                                    _NotificationCard(
                                      item: groups[i].items[j],
                                      style: _styleFor(groups[i].items[j]),
                                      timeLabel: _formatTimestamp(
                                        groups[i].items[j]['timestamp'],
                                      ),
                                      onTap: () =>
                                          _openItem(groups[i].items[j]),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayGroup {
  _DayGroup({required this.key, required this.date, required this.items});

  final String key;
  final DateTime? date;
  final List<Map<String, dynamic>> items;
}

class _NoticeStyle {
  const _NoticeStyle({
    required this.icon,
    required this.accent,
    required this.label,
  });

  final IconData icon;
  final Color accent;
  final String label;
}

class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: HomePageTheme.inkPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  AppTexts.clearAllNotifications,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateOrderBar extends StatelessWidget {
  const _DateOrderBar({required this.newestFirst, required this.onChanged});

  final bool newestFirst;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _OrderPill(
              label: AppTexts.notificationsNewest,
              selected: newestFirst,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _OrderPill(
              label: AppTexts.notificationsOldest,
              selected: !newestFirst,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderPill extends StatelessWidget {
  const _OrderPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? HomePageTheme.inkPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.label,
    required this.count,
    required this.children,
  });

  final String label;
  final int count;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: HomePageTheme.surfaceMuted,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(height: 1, color: HomePageTheme.hairline),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.style,
    required this.timeLabel,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final _NoticeStyle style;
  final String timeLabel;
  final VoidCallback onTap;

  static final RegExp _tagExp = RegExp(r'<[^>]*>', multiLine: true);
  static final RegExp _breakExp = RegExp(r'<br\s*/?>', caseSensitive: false);

  static String _plainText(String raw) {
    var text = raw.replaceAll(_breakExp, ' ');
    text = text.replaceAll(_tagExp, '');
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  @override
  Widget build(BuildContext context) {
    final titleRaw = _plainText(NotificationService.effectiveInboxTitle(item));
    final title = titleRaw.isEmpty ? AppTexts.genericNotification : titleRaw;
    final body = _plainText(NotificationService.effectiveInboxBody(item));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: style.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(style.icon, size: 20, color: style.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: style.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            style.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                              color: style.accent,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (timeLabel.isNotEmpty)
                          Text(
                            timeLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        height: 1.25,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: HomePageTheme.inkMuted,
                          height: 1.4,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: HomePageTheme.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: HomePageTheme.hairline),
                boxShadow: HomePageTheme.cardShadow,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 34,
                color: AppColors.primary2,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              AppTexts.noNotificationsYet,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppTexts.notificationsEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                height: 1.4,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
