import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/clubs/club_activity.dart';
import 'package:liste/screens/listener_flow/clubs/club_invite.dart';
import 'package:liste/screens/listener_flow/clubs/club_style.dart';
import 'package:liste/screens/listener_flow/clubs/club_listen_reminders.dart';
import 'package:liste/screens/listener_flow/clubs/club_pick_suggestion_sheet.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:uuid/uuid.dart';

class ListeningClubDetailPage extends StatelessWidget {
  const ListeningClubDetailPage({
    super.key,
    required this.clubId,
    required this.onPlay,
  });

  final String clubId;
  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('listening_clubs').doc(clubId);

  Future<void> _changePhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final url = await CloudinaryService.uploadImage(picked.path);
      await _doc.update({'imageUrl': url});
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _join() async {
    if (_uid.isEmpty) return;
    try {
      await _doc.update({
        'memberIds': FieldValue.arrayUnion([_uid]),
      });
      unawaited(ClubActivity.recordVisit(clubId));
      unawaited(ClubListenReminders.syncForCurrentUser());
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _leave(BuildContext context, ListeningClub club) async {
    if (_uid.isEmpty || club.isOwner(_uid)) return;
    try {
      await _doc.update({
        'memberIds': FieldValue.arrayRemove([_uid]),
      });
      unawaited(ClubListenReminders.cancelClub(club.id, club.listenTimes));
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppTexts.premiumClubDelete),
        content: Text(AppTexts.premiumClubDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppTexts.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final snap = await _doc.get();
      final data = snap.data();
      if (data != null) {
        final club = ListeningClub.fromDoc(clubId, data);
        unawaited(ClubListenReminders.cancelClub(club.id, club.listenTimes));
      }
      await _doc.delete();
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _saveTimes(ListeningClub club, List<ClubListenTime> times) async {
    await _doc.update({
      'listenTimes': times.map((t) => t.toMap()).toList(),
    });
    unawaited(() async {
      await ClubListenReminders.cancelClub(club.id, club.listenTimes);
      final updated = ListeningClub(
        id: club.id,
        name: club.name,
        ownerId: club.ownerId,
        ownerName: club.ownerName,
        imageUrl: club.imageUrl,
        memberIds: club.memberIds,
        weeklyGoal: club.weeklyGoal,
        createdAt: club.createdAt,
        listenTimes: times,
        suggestions: club.suggestions,
        discussions: club.discussions,
      );
      await ClubListenReminders.scheduleClub(updated);
    }());
  }

  Future<void> _saveSuggestions(
    ListeningClub club,
    List<ClubSuggestion> suggestions,
  ) {
    return _doc.update({
      'suggestions': suggestions.map((s) => s.toMap()).toList(),
    });
  }

  Future<void> _addTime(BuildContext context, ListeningClub club) async {
    final added = await showDialog<ClubListenTime>(
      context: context,
      builder: (_) => const _AddListenTimeDialog(),
    );
    if (added == null) return;
    try {
      await _saveTimes(club, [...club.listenTimes, added]);
      unawaited(
        NotificationService().notifyClubListenTime(
          clubId: club.id,
          clubName: club.name,
          listenTimeId: added.id,
          weekday: added.weekday,
          hour: added.hour,
          minute: added.minute,
          label: added.label,
          memberIds: [...club.memberIds, club.ownerId],
        ),
      );
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _addSuggestion(BuildContext context, ListeningClub club) async {
    final taken = club.suggestions.map((s) => s.uuid).toSet();
    final episode = await showModalBottomSheet<EpisodeModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomePageTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ClubPickSuggestionSheet(takenUuids: taken),
    );
    if (episode == null || !episode.hasPlayableMedia) return;
    if (club.suggestions.any((s) => s.uuid == episode.uuid)) return;
    try {
      await _saveSuggestions(club, [
        ...club.suggestions,
        ClubSuggestion.fromEpisode(episode, id: const Uuid().v4()),
      ]);
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  void _playSuggestion(ListeningClub club, ClubSuggestion suggestion) {
    final playable = club.suggestions.where((s) => s.isPlayable).toList();
    if (playable.isEmpty || !suggestion.isPlayable) return;
    final start = playable.indexWhere((s) => s.id == suggestion.id);
    final ordered = start <= 0
        ? playable
        : [...playable.sublist(start), ...playable.sublist(0, start)];
    onPlay(
      ordered.first.toEpisode(),
      Duration.zero,
      ordered.map((s) => s.toEpisode()).toList(),
    );
    unawaited(
      ClubActivity.recordListen(
        club.id,
        episodeId: suggestion.uuid,
        episodeTitle: suggestion.title,
      ),
    );
  }

  void _returnToMain(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _doc.snapshots(),
        builder: (context, snap) {
          final data = snap.data?.data();
          if (snap.connectionState == ConnectionState.waiting && data == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (data == null) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(child: Text(AppTexts.premiumClubsEmpty)),
            );
          }
          final club = ListeningClub.fromDoc(clubId, data);
          final uid = _uid;
          final admin = club.isOwner(uid);
          final member = club.isMember(uid);

          final accent = clubAccent(club.name);
          return Scaffold(
            backgroundColor: HomePageTheme.canvas,
            appBar: AppBar(
              backgroundColor: HomePageTheme.canvas,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: Text(
                club.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              titleSpacing: 0,
              actions: [
                IconButton(
                  tooltip: AppTexts.clubInvite,
                  onPressed: () => openClubInviteSheet(context, club: club),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                ),
                if (admin)
                  IconButton(
                    tooltip: AppTexts.premiumClubDelete,
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline_rounded),
                  )
                else if (member)
                  TextButton(
                    onPressed: () => _leave(context, club),
                    style: TextButton.styleFrom(
                      foregroundColor: HomePageTheme.inkMuted,
                    ),
                    child: Text(AppTexts.premiumClubLeave),
                  ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                _ClubPresence(clubId: club.id),
                _ClubCover(
                  club: club,
                  accent: accent,
                  isAdmin: admin,
                  onChangePhoto: admin ? _changePhoto : null,
                ),
                const SizedBox(height: 12),
                _ClubTodayStats(clubId: club.id, accent: accent),
                if (!member) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _join,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      child: Text(AppTexts.premiumClubJoin),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _SectionCard(
                  accent: accent,
                  icon: Icons.schedule_rounded,
                  title: AppTexts.premiumClubListenTimes,
                  actionLabel: admin ? AppTexts.premiumClubAddTime : null,
                  onAction: admin ? () => _addTime(context, club) : null,
                  child: club.listenTimes.isEmpty
                      ? _EmptyHint(AppTexts.premiumClubNoTimes)
                      : Column(
                          children: [
                            for (final time in club.listenTimes)
                              _TimeTile(
                                time: time,
                                accent: accent,
                                isAdmin: admin,
                                onRemove: admin
                                    ? () => _saveTimes(
                                          club,
                                          club.listenTimes
                                              .where((t) => t.id != time.id)
                                              .toList(),
                                        )
                                    : null,
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  accent: accent,
                  icon: Icons.queue_music_rounded,
                  title: AppTexts.premiumClubSuggestions,
                  actionLabel:
                      member ? AppTexts.premiumClubAddSuggestion : null,
                  onAction:
                      member ? () => _addSuggestion(context, club) : null,
                  child: club.suggestions.isEmpty
                      ? _EmptyHint(AppTexts.premiumClubNoSuggestions)
                      : Column(
                          children: [
                            for (final suggestion in club.suggestions)
                              _SuggestionRow(
                                suggestion: suggestion,
                                accent: accent,
                                isAdmin: admin,
                                onPlay: suggestion.isPlayable
                                    ? () {
                                        _playSuggestion(club, suggestion);
                                        _returnToMain(context);
                                      }
                                    : null,
                                onRemove: admin
                                    ? () => _saveSuggestions(
                                          club,
                                          club.suggestions
                                              .where((s) => s.id != suggestion.id)
                                              .toList(),
                                        )
                                    : null,
                              ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ClubCover extends StatelessWidget {
  const _ClubCover({
    required this.club,
    required this.accent,
    required this.isAdmin,
    this.onChangePhoto,
  });

  final ListeningClub club;
  final Color accent;
  final bool isAdmin;
  final Future<void> Function()? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    final host = club.ownerName.trim().isEmpty
        ? AppTexts.premiumClubAdmin
        : club.ownerName.trim();
    final deep = Color.lerp(accent, const Color(0xFF120E18), 0.55)!;
    final next = nextClubListen(club.listenTimes, DateTime.now());
    final nextLabel = next == null
        ? AppTexts.premiumClubListenTimes
        : _shortWhen(context, next);
    final hasPhoto = club.imageUrl.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: HomePageTheme.heroShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned.fill(
              child: clubPhoto(
                name: club.name,
                imageUrl: club.imageUrl,
                monogramSize: 36,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: hasPhoto ? 0.12 : 0.0),
                      deep.withValues(alpha: 0.94),
                    ],
                    stops: const [0.28, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (isAdmin)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            AppTexts.premiumClubYouAdmin,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (onChangePhoto != null)
                        _PhotoButton(
                          tooltip: AppTexts.clubPhoto,
                          onPressed: onChangePhoto!,
                        ),
                    ],
                  ),
                  SizedBox(height: hasPhoto ? 78 : 28),
                  Text(
                    club.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$host · ${AppTexts.premiumClubMembers(club.memberIds.length)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _CoverStat(
                        icon: Icons.flag_rounded,
                        label: AppTexts.clubWeeklyGoal(club.weeklyGoal),
                      ),
                      const SizedBox(width: 8),
                      _CoverStat(
                        icon: Icons.schedule_rounded,
                        label: nextLabel,
                      ),
                      const SizedBox(width: 8),
                      _CoverStat(
                        icon: Icons.queue_music_rounded,
                        label: '${club.suggestions.length}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortWhen(BuildContext context, DateTime when) {
    final locale = context.locale.languageCode;
    final day = DateFormat.E(locale).format(when);
    final clock = TimeOfDay.fromDateTime(when).format(context);
    return '$day · $clock';
  }
}

class _PhotoButton extends StatefulWidget {
  const _PhotoButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final Future<void> Function() onPressed;

  @override
  State<_PhotoButton> createState() => _PhotoButtonState();
}

class _PhotoButtonState extends State<_PhotoButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: widget.tooltip,
        onPressed: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                try {
                  await widget.onPressed();
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.photo_camera_rounded, color: Colors.white),
      ),
    );
  }
}

class _CoverStat extends StatelessWidget {
  const _CoverStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubPresence extends StatefulWidget {
  const _ClubPresence({required this.clubId});

  final String clubId;

  @override
  State<_ClubPresence> createState() => _ClubPresenceState();
}

class _ClubPresenceState extends State<_ClubPresence> {
  @override
  void initState() {
    super.initState();
    unawaited(ClubActivity.recordVisit(widget.clubId));
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ClubTodayStats extends StatelessWidget {
  const _ClubTodayStats({required this.clubId, required this.accent});

  final String clubId;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ClubActivity.watchToday(clubId),
      builder: (context, snap) {
        final data = snap.data?.data();
        final entered = ClubActivity.people(data?['visits']);
        final listened = ClubActivity.people(data?['listens'], withListen: true);
        return _SectionCard(
          accent: accent,
          icon: Icons.insights_rounded,
          title: AppTexts.clubStatsToday,
          child: entered.isEmpty && listened.isEmpty
              ? _EmptyHint(AppTexts.clubStatsNone)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entered.isNotEmpty)
                      _StatGroup(
                        accent: accent,
                        icon: Icons.login_rounded,
                        label: AppTexts.clubStatsEntered,
                        count: entered.length,
                        people: entered,
                      ),
                    if (entered.isNotEmpty && listened.isNotEmpty)
                      const SizedBox(height: 10),
                    if (listened.isNotEmpty)
                      _StatGroup(
                        accent: accent,
                        icon: Icons.headphones_rounded,
                        label: AppTexts.clubStatsListened,
                        count: listened.length,
                        people: listened,
                        showTitle: true,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _StatGroup extends StatelessWidget {
  const _StatGroup({
    required this.accent,
    required this.icon,
    required this.label,
    required this.count,
    required this.people,
    this.showTitle = false,
  });

  final Color accent;
  final IconData icon;
  final String label;
  final int count;
  final List<ClubDayPerson> people;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 6),
            Text(
              '$label · $count',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (people.isEmpty)
          Text(
            AppTexts.clubStatsNone,
            style: TextStyle(fontSize: 12, color: HomePageTheme.inkMuted),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final person in people)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: HomePageTheme.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _personLabel(person),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  String _personLabel(ClubDayPerson person) {
    final title = person.title.trim();
    if (showTitle && title.isNotEmpty) {
      final extra = person.count > 1 ? ' · ${person.count}' : '';
      return '${person.name}$extra · $title';
    }
    if (person.count > 1) return '${person.name} · ${person.count}';
    return person.name;
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.accent,
    required this.icon,
    required this.title,
    required this.child,
    this.actionLabel,
    this.onAction,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ),
              if (actionLabel != null && onAction != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: accent.withValues(alpha: 0.12),
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, top: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          height: 1.35,
          color: HomePageTheme.inkMuted,
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.time,
    required this.accent,
    required this.isAdmin,
    this.onRemove,
  });

  final ClubListenTime time;
  final Color accent;
  final bool isAdmin;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale.languageCode;
    final day = DateFormat.E(locale).format(DateTime(2024, 1, time.weekday));
    final fullDay = DateFormat.EEEE(locale).format(DateTime(2024, 1, time.weekday));
    final clock = TimeOfDay(hour: time.hour, minute: time.minute).format(context);
    final label = time.label.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 4, 8),
        decoration: BoxDecoration(
          color: HomePageTheme.canvas,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 52),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                day,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$fullDay · $clock',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  if (label.isNotEmpty)
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (isAdmin)
              IconButton(
                icon: Icon(Icons.close, size: 18, color: HomePageTheme.inkMuted),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                onPressed: onRemove == null
                    ? null
                    : () async {
                        try {
                          await onRemove!();
                        } catch (e) {
                          Toasts.displayToast(e.toString());
                        }
                      },
              ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.accent,
    required this.isAdmin,
    this.onPlay,
    this.onRemove,
  });

  final ClubSuggestion suggestion;
  final Color accent;
  final bool isAdmin;
  final VoidCallback? onPlay;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final source = suggestion.podcastName.isEmpty
        ? suggestion.source
        : suggestion.podcastName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onPlay,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 4, 8),
            child: Row(
              children: [
                _Artwork(url: suggestion.imageUrl, accent: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        suggestion.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      if (source.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          source,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onPlay != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: Material(
                      color: accent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onPlay,
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (isAdmin)
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      size: 18,
                      color: HomePageTheme.inkMuted,
                    ),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                    onPressed: onRemove == null
                        ? null
                        : () async {
                            try {
                              await onRemove!();
                            } catch (e) {
                              Toasts.displayToast(e.toString());
                            }
                          },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.url, required this.accent});

  final String url;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 52,
        height: 52,
        child: trimmed.isEmpty
            ? _fallback()
            : Image.network(
                trimmed,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(),
              ),
      ),
    );
  }

  Widget _fallback() {
    return ColoredBox(
      color: accent.withValues(alpha: 0.14),
      child: Icon(Icons.podcasts_rounded, color: accent, size: 22),
    );
  }
}

class _AddListenTimeDialog extends StatefulWidget {
  const _AddListenTimeDialog();

  @override
  State<_AddListenTimeDialog> createState() => _AddListenTimeDialogState();
}

class _AddListenTimeDialogState extends State<_AddListenTimeDialog> {
  late final TextEditingController _label;
  int _weekday = DateTime.now().weekday;
  TimeOfDay _time = TimeOfDay.now();

  @override
  void initState() {
    super.initState();
    _label = TextEditingController();
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppTexts.premiumClubAddTime),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            initialValue: _weekday,
            decoration: InputDecoration(labelText: AppTexts.premiumClubWeekday),
            items: [
              for (var day = 1; day <= 7; day++)
                DropdownMenuItem(
                  value: day,
                  child: Text(
                    DateFormat.EEEE(context.locale.languageCode).format(
                      DateTime(2024, 1, day),
                    ),
                  ),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              _weekday = value;
            },
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppTexts.premiumClubClock),
            subtitle: Text(_time.format(context)),
            trailing: const Icon(Icons.access_time_rounded),
            onTap: () async {
              final next = await showTimePicker(
                context: context,
                initialTime: _time,
              );
              if (next == null) return;
              setState(() => _time = next);
            },
          ),
          TextField(
            controller: _label,
            decoration: InputDecoration(
              hintText: AppTexts.premiumClubTimeLabelHint,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppTexts.cancel),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              ClubListenTime(
                id: const Uuid().v4(),
                weekday: _weekday,
                hour: _time.hour,
                minute: _time.minute,
                label: _label.text.trim(),
              ),
            );
          },
          child: Text(AppTexts.saveChanges),
        ),
      ],
    );
  }
}
