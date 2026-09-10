import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    NotificationService.markInboxAsRead();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    await NotificationService.syncSuggestionBroadcastsIntoInbox();
    await ListenerCheersStore.syncIncomingIntoInbox();
    final data = await NotificationService.getInboxNotifications();
    if (!mounted) return;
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
    final contentType = (item['contentType'] ??
            (nested is Map ? nested['contentType'] : null))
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
    if (diff.inMinutes < 60) return AppTexts.notificationMinutesAgo(diff.inMinutes);
    if (diff.inHours < 24 && date.day == now.day) {
      return AppTexts.notificationHoursAgo(diff.inHours);
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      return AppTexts.yesterday;
    }
    return DateFormat.MMMd(Localizations.localeOf(context).toString())
        .add_jm()
        .format(date);
  }

  bool _isToday(dynamic rawTimestamp) {
    if (rawTimestamp is! int) return false;
    final date = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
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
    final today = _notifications.where((n) => _isToday(n['timestamp'])).toList();
    final earlier =
        _notifications.where((n) => !_isToday(n['timestamp'])).toList();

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
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: HomePageTheme.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.notifications_rounded,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                  ],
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
                                if (today.isNotEmpty) ...[
                                  _SectionLabel(label: AppTexts.notificationsToday),
                                  const SizedBox(height: 10),
                                  ...today.map(_cardFor),
                                ],
                                if (today.isNotEmpty && earlier.isNotEmpty)
                                  const SizedBox(height: 18),
                                if (earlier.isNotEmpty) ...[
                                  _SectionLabel(
                                    label: today.isEmpty
                                        ? AppTexts.allNotifications
                                        : AppTexts.notificationsEarlier,
                                  ),
                                  const SizedBox(height: 10),
                                  ...earlier.map(_cardFor),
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

  Widget _cardFor(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _NotificationCard(
        item: item,
        style: _styleFor(item),
        timeLabel: _formatTimestamp(item['timestamp']),
        onTap: () => _openItem(item),
      ),
    );
  }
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        color: HomePageTheme.inkMuted,
      ),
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
    final title =
        titleRaw.isEmpty ? AppTexts.genericNotification : titleRaw;
    final body = _plainText(NotificationService.effectiveInboxBody(item));

    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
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
                    const SizedBox(height: 8),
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
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: HomePageTheme.inkMuted,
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
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HomePageTheme.surface,
                border: Border.all(color: HomePageTheme.hairline),
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 40,
                color: HomePageTheme.inkPrimary,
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
