import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/services/episode_broadcast_quota.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/notify_new_episode.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/widgets/arabic_notification_copy.dart';

class AnnounceEpisodeSheet extends StatefulWidget {
  const AnnounceEpisodeSheet({
    super.key,
    required this.episodes,
    this.initialEpisode,
  });

  final List<PodcastEpisodePublishModel> episodes;
  final PodcastEpisodePublishModel? initialEpisode;

  static Future<bool?> show(
    BuildContext context, {
    required List<PodcastEpisodePublishModel> episodes,
    PodcastEpisodePublishModel? initialEpisode,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AnnounceEpisodeSheet(
        episodes: episodes,
        initialEpisode: initialEpisode,
      ),
    );
  }

  @override
  State<AnnounceEpisodeSheet> createState() => _AnnounceEpisodeSheetState();
}

class _AnnounceEpisodeSheetState extends State<AnnounceEpisodeSheet> {
  late final List<PodcastEpisodePublishModel> _announceable;
  PodcastEpisodePublishModel? _selected;
  ArabicNotificationSuggestion _selectedCopy = arabicNotificationSuggestions.first;
  String _podcastName = 'بودكاست';
  int _remaining = EpisodeBroadcastQuota.maxPerWeek;
  bool _loadingQuota = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _announceable = widget.episodes
        .where(
          (e) =>
              e.title.trim().isNotEmpty &&
              !e.isFromRss &&
              e.contentType != ContentType.rss,
        )
        .toList();
    _selected = widget.initialEpisode != null &&
            _announceable.any((e) => e.uuid == widget.initialEpisode!.uuid)
        ? _announceable.firstWhere((e) => e.uuid == widget.initialEpisode!.uuid)
        : (_announceable.isNotEmpty ? _announceable.first : null);
    _loadQuota();
    _loadPodcastName();
  }

  Future<void> _loadPodcastName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('podcasts').doc(uid).get();
      final name = doc.data()?['podcastName']?.toString().trim();
      if (!mounted) return;
      if (name != null && name.isNotEmpty) {
        setState(() => _podcastName = name);
      }
    } catch (_) {}
  }

  Future<void> _loadQuota() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loadingQuota = false);
      return;
    }
    final remaining =
        await NotificationService().remainingWeeklyNewEpisodeBroadcasts(uid);
    if (!mounted) return;
    setState(() {
      _remaining = remaining;
      _loadingQuota = false;
    });
  }

  void _addSuggestion(
    List<_EpisodeSuggestion> out,
    Set<String> used,
    PodcastEpisodePublishModel episode, {
    required String label,
    required String reason,
    required IconData icon,
  }) {
    if (used.contains(episode.uuid)) return;
    used.add(episode.uuid);
    out.add(
      _EpisodeSuggestion(
        label: label,
        reason: reason,
        episode: episode,
        icon: icon,
      ),
    );
  }

  List<_EpisodeSuggestion> _buildSuggestions() {
    if (_announceable.isEmpty) return const [];
    final suggestions = <_EpisodeSuggestion>[];
    final used = <String>{};

    _addSuggestion(
      suggestions,
      used,
      _announceable.first,
      label: 'أحدث حلقة',
      reason: 'حلقتك الجديدة جاهزة للظهور للجميع.',
      icon: Icons.fiber_new_rounded,
    );

    final byLikes = [..._announceable]
      ..sort((a, b) => b.stats.likesCount.compareTo(a.stats.likesCount));
    if (byLikes.first.stats.likesCount > 0) {
      _addSuggestion(
        suggestions,
        used,
        byLikes.first,
        label: 'الأكثر إعجاباً',
        reason: 'هذه الحلقة نالت القلوب — شاركها على نطاق أوسع.',
        icon: Icons.favorite_rounded,
      );
    }

    final byListeners = [..._announceable]
      ..sort(
        (a, b) => b.stats.listenersCount.compareTo(a.stats.listenersCount),
      );
    if (byListeners.first.stats.listenersCount > 0) {
      _addSuggestion(
        suggestions,
        used,
        byListeners.first,
        label: 'الأكثر استماعاً',
        reason: 'المستمعون يعودون إليها — زِد انتشارها.',
        icon: Icons.trending_up_rounded,
      );
    }

    final byComments = [..._announceable]
      ..sort(
        (a, b) => b.stats.commentsCount.compareTo(a.stats.commentsCount),
      );
    if (byComments.first.stats.commentsCount > 0) {
      _addSuggestion(
        suggestions,
        used,
        byComments.first,
        label: 'الأكثر تفاعلاً',
        reason: 'نقاش حيّ في التعليقات — أشعل الحماس من جديد.',
        icon: Icons.chat_bubble_rounded,
      );
    }

    // Needs a boost: least listeners among owned episodes.
    final byQuiet = [..._announceable]
      ..sort(
        (a, b) => a.stats.listenersCount.compareTo(b.stats.listenersCount),
      );
    _addSuggestion(
      suggestions,
      used,
      byQuiet.first,
      label: 'تحتاج دفعة',
      reason: 'حلقة هادئة تستحق أن يكتشفها جمهور أوسع.',
      icon: Icons.rocket_launch_rounded,
    );

    // Balanced pick: middle of the list if available.
    if (_announceable.length >= 3) {
      final mid = _announceable[_announceable.length ~/ 2];
      _addSuggestion(
        suggestions,
        used,
        mid,
        label: 'اكتشاف جديد',
        reason: 'فاجئ مستمعيك بحلقة قد تكون فاتتهم.',
        icon: Icons.auto_awesome_rounded,
      );
    }

    // Strong engagement ratio (likes vs listeners) when possible.
    PodcastEpisodePublishModel? bestRatio;
    var bestScore = -1.0;
    for (final e in _announceable) {
      if (e.stats.listenersCount < 3) continue;
      final score = e.stats.likesCount / e.stats.listenersCount;
      if (score > bestScore) {
        bestScore = score;
        bestRatio = e;
      }
    }
    if (bestRatio != null && bestScore > 0) {
      _addSuggestion(
        suggestions,
        used,
        bestRatio,
        label: 'أعلى تفاعل',
        reason: 'نسبة إعجاب عالية — جمهورها متحمّس.',
        icon: Icons.local_fire_department_rounded,
      );
    }

    return suggestions.take(7).toList();
  }

  String get _previewTitle {
    final ep = _selected;
    if (ep == null) return '';
    return _selectedCopy.title(podcast: _podcastName, episode: ep.title.trim());
  }

  String get _previewBody {
    final ep = _selected;
    if (ep == null) return '';
    return _selectedCopy.body(podcast: _podcastName, episode: ep.title.trim());
  }

  Future<void> _send() async {
    final episode = _selected;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (episode == null || uid == null || _sending) return;
    if (_remaining <= 0) {
      return;
    }

    setState(() => _sending = true);
    HapticFeedback.mediumImpact();
    final result = await announceEpisodeToAllUsers(
      publisherUserId: uid,
      episode: episode,
      notificationTitle: _previewTitle,
      notificationBody: _previewBody,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (result == NewEpisodeNotifyResult.queued) {
      Navigator.of(context).pop(true);
    } else if (result == NewEpisodeNotifyResult.quotaExceeded ||
        result == NewEpisodeNotifyResult.alreadyQueued) {
      await _loadQuota();
    }
  }

  @override
  Widget build(BuildContext context) {
    final max = EpisodeBroadcastQuota.maxPerWeek;
    final suggestions = _buildSuggestions();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: HomePageTheme.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: HomePageTheme.surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          HomePageTheme.radiusSm,
                        ),
                      ),
                      child: Icon(
                        Icons.campaign_rounded,
                        color: HomePageTheme.inkPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppTexts.announceEpisodeTitle,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  AppTexts.announceEpisodeEncourage,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: HomePageTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: HomePageTheme.hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        color: _remaining > 0
                            ? HomePageTheme.inkPrimary
                            : Colors.orange.shade800,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _loadingQuota
                              ? '…'
                              : AppTexts.episodeBroadcastRemaining(
                                  _remaining,
                                  max,
                                ),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_announceable.isEmpty)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    AppTexts.announceNoEpisodes,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: HomePageTheme.inkMuted),
                  ),
                ),
              ),
            )
          else ...[
            if (suggestions.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  'مقترحات الحلقات',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: suggestions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final s = suggestions[index];
                    final selected = _selected?.uuid == s.episode.uuid;
                    return _SuggestionCard(
                      suggestion: s,
                      selected: selected,
                      onTap: () => setState(() => _selected = s.episode),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Text(
                'نصوص الإشعار (عربي)',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: arabicNotificationSuggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final copy = arabicNotificationSuggestions[index];
                  final selected = _selectedCopy.id == copy.id;
                  return ChoiceChip(
                    label: Text(
                      copy.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: selected
                            ? HomePageTheme.canvas
                            : HomePageTheme.inkPrimary,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCopy = copy),
                    selectedColor: HomePageTheme.inkPrimary,
                    backgroundColor: HomePageTheme.surface,
                    side: BorderSide(
                      color: selected
                          ? HomePageTheme.inkPrimary
                          : HomePageTheme.hairline,
                    ),
                    showCheckmark: false,
                  );
                },
              ),
            ),
            if (_selected != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: HomePageTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: HomePageTheme.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'معاينة الإشعار',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _previewTitle,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _previewBody,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
              child: Text(
                'أو اختر أي حلقة',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: _announceable.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final ep = _announceable[index];
                  final selected = _selected?.uuid == ep.uuid;
                  return _EpisodePickTile(
                    episode: ep,
                    selected: selected,
                    onTap: () => setState(() => _selected = ep),
                  );
                },
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + bottomInset),
            child: SizedBox(
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
                  color: _selected != null && _remaining > 0 && !_sending
                      ? HomePageTheme.inkPrimary
                      : HomePageTheme.surfaceMuted,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _selected != null &&
                            _remaining > 0 &&
                            !_sending &&
                            !_loadingQuota
                        ? _send
                        : null,
                    child: Center(
                      child: _sending
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: HomePageTheme.canvas,
                              ),
                            )
                          : Text(
                              _remaining <= 0
                                  ? AppTexts.announceLimitReachedShort
                                  : AppTexts.announceSendButton,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: _selected != null && _remaining > 0
                                    ? HomePageTheme.canvas
                                    : HomePageTheme.inkMuted,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeSuggestion {
  const _EpisodeSuggestion({
    required this.label,
    required this.reason,
    required this.episode,
    required this.icon,
  });

  final String label;
  final String reason;
  final PodcastEpisodePublishModel episode;
  final IconData icon;
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.selected,
    required this.onTap,
  });

  final _EpisodeSuggestion suggestion;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? HomePageTheme.inkPrimary
          : HomePageTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? HomePageTheme.inkPrimary
                  : HomePageTheme.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    suggestion.icon,
                    size: 16,
                    color: selected
                        ? HomePageTheme.canvas
                        : HomePageTheme.inkPrimary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      suggestion.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: selected
                            ? HomePageTheme.canvas
                            : HomePageTheme.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                suggestion.episode.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: selected
                      ? HomePageTheme.canvas
                      : HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                suggestion.reason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.25,
                  color: selected
                      ? HomePageTheme.canvas.withValues(alpha: 0.72)
                      : HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EpisodePickTile extends StatelessWidget {
  const _EpisodePickTile({
    required this.episode,
    required this.selected,
    required this.onTap,
  });

  final PodcastEpisodePublishModel episode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? HomePageTheme.inkPrimary
          : HomePageTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? HomePageTheme.inkPrimary : HomePageTheme.hairline,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: episode.imageUrl.trim().isEmpty
                      ? const CoverPlaceholder(iconSize: 22)
                      : CachedNetworkImage(
                          imageUrl: episode.imageUrl,
                          fit: BoxFit.cover,
                          width: 52,
                          height: 52,
                          placeholder: (context, url) =>
                              const CoverPlaceholder(iconSize: 22),
                          errorWidget: (context, url, error) =>
                              const CoverPlaceholder(iconSize: 22),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      episode.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: selected
                            ? HomePageTheme.canvas
                            : HomePageTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${episode.stats.likesCount} ♥  ·  ${episode.stats.listenersCount} ▶',
                      style: TextStyle(
                        fontSize: 11,
                        color: selected
                            ? HomePageTheme.canvas.withValues(alpha: 0.72)
                            : HomePageTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected
                    ? HomePageTheme.canvas
                    : HomePageTheme.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
