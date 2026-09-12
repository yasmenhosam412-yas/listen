import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/clubs/club_invite.dart';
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

  Future<void> _join() async {
    if (_uid.isEmpty) return;
    try {
      await _doc.update({
        'memberIds': FieldValue.arrayUnion([_uid]),
      });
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

          return Scaffold(
            backgroundColor: HomePageTheme.canvas,
            appBar: AppBar(
              title: Text(
                club.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                _ClubMetaStrip(club: club, isAdmin: admin),
                if (!member) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _join,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: HomePageTheme.hairline),
                      ),
                      child: Text(AppTexts.premiumClubJoin),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _SectionHeader(
                  title: AppTexts.premiumClubListenTimes,
                  actionLabel: admin ? AppTexts.premiumClubAddTime : null,
                  onAction: admin ? () => _addTime(context, club) : null,
                ),
                if (club.listenTimes.isEmpty)
                  _EmptyHint(AppTexts.premiumClubNoTimes)
                else
                  ...club.listenTimes.map((time) {
                    return _TimeTile(
                      time: time,
                      isAdmin: admin,
                      onRemove: admin
                          ? () => _saveTimes(
                                club,
                                club.listenTimes
                                    .where((t) => t.id != time.id)
                                    .toList(),
                              )
                          : null,
                    );
                  }),
                const SizedBox(height: 14),
                Divider(height: 1, color: HomePageTheme.hairline),
                const SizedBox(height: 14),
                _SectionHeader(
                  title: AppTexts.premiumClubSuggestions,
                  actionLabel: admin ? AppTexts.premiumClubAddSuggestion : null,
                  onAction: admin ? () => _addSuggestion(context, club) : null,
                ),
                if (club.suggestions.isEmpty)
                  _EmptyHint(AppTexts.premiumClubNoSuggestions)
                else
                  ...club.suggestions.map((suggestion) {
                    return _SuggestionRow(
                      suggestion: suggestion,
                      isAdmin: admin,
                      onPlay: suggestion.isPlayable
                          ? () {
                              _playSuggestion(club, suggestion);
                              Navigator.pop(context);
                              Navigator.pop(context);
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
                    );
                  }),
                const SizedBox(height: 14),
                Divider(height: 1, color: HomePageTheme.hairline),
                const SizedBox(height: 14),
                _SectionHeader(title: AppTexts.clubDiscussions),
                if (club.discussions.isEmpty)
                  _EmptyHint(AppTexts.clubDiscussionsEmpty)
                else
                  ...club.discussions.take(12).map((item) {
                    return _DiscussionRow(
                      discussion: item,
                      onOpen: item.episodeUuid.isNotEmpty &&
                              item.mediaUrl.trim().isNotEmpty
                          ? () {
                              final ep = EpisodeModel(
                                uuid: item.episodeUuid,
                                title: item.episodeTitle,
                                description: '',
                                mediaUrl: item.mediaUrl,
                                imageUrl: item.imageUrl,
                                source: 'Club',
                              );
                              onPlay(ep, Duration.zero, [ep]);
                              Navigator.pop(context);
                              Navigator.pop(context);
                            }
                          : null,
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ClubMetaStrip extends StatelessWidget {
  const _ClubMetaStrip({required this.club, required this.isAdmin});

  final ListeningClub club;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final adminName = club.ownerName.trim().isEmpty
        ? AppTexts.premiumClubAdmin
        : club.ownerName.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${AppTexts.premiumClubMembers(club.memberIds.length)} · ${AppTexts.premiumClubAdmin}: $adminName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ),
          if (isAdmin)
            Text(
              AppTexts.premiumClubYouAdmin,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(40, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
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
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, color: HomePageTheme.inkMuted),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.time,
    required this.isAdmin,
    this.onRemove,
  });

  final ClubListenTime time;
  final bool isAdmin;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final day = DateFormat.EEEE(context.locale.languageCode).format(
      DateTime(2024, 1, time.weekday),
    );
    final clock =
        TimeOfDay(hour: time.hour, minute: time.minute).format(context);
    final label = time.label.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            Icons.schedule_rounded,
            size: 18,
            color: HomePageTheme.inkMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$day · $clock',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
              icon: const Icon(Icons.close, size: 18),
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
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.isAdmin,
    this.onPlay,
    this.onRemove,
  });

  final ClubSuggestion suggestion;
  final bool isAdmin;
  final VoidCallback? onPlay;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final source = suggestion.podcastName.isEmpty
        ? suggestion.source
        : suggestion.podcastName;
    return InkWell(
      onTap: onPlay,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: HomePageTheme.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.podcasts_rounded,
                size: 18,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    suggestion.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  if (source.isNotEmpty)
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
              ),
            ),
            if (isAdmin)
              IconButton(
                icon: const Icon(Icons.close, size: 18),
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
              )
            else if (onPlay != null)
              Icon(
                Icons.play_arrow_rounded,
                color: HomePageTheme.inkMuted,
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscussionRow extends StatelessWidget {
  const _DiscussionRow({
    required this.discussion,
    this.onOpen,
  });

  final ClubDiscussion discussion;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final author = discussion.authorName.trim().isEmpty
        ? AppTexts.premiumClubAdmin
        : discussion.authorName.trim();
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 18,
              color: HomePageTheme.inkMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    discussion.question,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$author · ${discussion.episodeTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (onOpen != null)
              Icon(
                Icons.play_arrow_rounded,
                size: 18,
                color: HomePageTheme.inkMuted,
              ),
          ],
        ),
      ),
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
