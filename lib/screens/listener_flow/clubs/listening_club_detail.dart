import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/offline_library/offline_playback.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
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
      await _doc.delete();
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _saveTimes(ListeningClub club, List<ClubListenTime> times) {
    return _doc.update({
      'listenTimes': times.map((t) => t.toMap()).toList(),
    });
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
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  Future<void> _addSuggestion(BuildContext context, ListeningClub club) async {
    final episode = await showModalBottomSheet<EpisodeModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomePageTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _PickSuggestionSheet(),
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
              title: Text(club.name),
              actions: [
                if (admin)
                  IconButton(
                    tooltip: AppTexts.premiumClubDelete,
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline_rounded),
                  )
                else if (member)
                  TextButton(
                    onPressed: () => _leave(context, club),
                    child: Text(AppTexts.premiumClubLeave),
                  ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _ClubMetaCard(club: club, isAdmin: admin),
                if (!member) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _join,
                    icon: const Icon(Icons.group_add_rounded),
                    label: Text(AppTexts.premiumClubJoin),
                  ),
                ],
                const SizedBox(height: 20),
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
                const SizedBox(height: 20),
                _SectionHeader(
                  title: AppTexts.premiumClubSuggestions,
                  actionLabel: admin ? AppTexts.premiumClubAddSuggestion : null,
                  onAction: admin ? () => _addSuggestion(context, club) : null,
                ),
                if (club.suggestions.isEmpty)
                  _EmptyHint(AppTexts.premiumClubNoSuggestions)
                else
                  ...club.suggestions.map((suggestion) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.podcasts_rounded),
                      title: Text(suggestion.title),
                      subtitle: Text(
                        suggestion.podcastName.isEmpty
                            ? suggestion.source
                            : suggestion.podcastName,
                      ),
                      onTap: suggestion.isPlayable
                          ? () {
                              _playSuggestion(club, suggestion);
                              Navigator.pop(context);
                              Navigator.pop(context);
                            }
                          : null,
                      trailing: admin
                          ? IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => _saveSuggestions(
                                club,
                                club.suggestions
                                    .where((s) => s.id != suggestion.id)
                                    .toList(),
                              ),
                            )
                          : suggestion.isPlayable
                              ? const Icon(Icons.play_arrow_rounded)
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

class _ClubMetaCard extends StatelessWidget {
  const _ClubMetaCard({required this.club, required this.isAdmin});

  final ListeningClub club;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final adminName = club.ownerName.trim().isEmpty
        ? AppTexts.premiumClubAdmin
        : club.ownerName.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppTexts.premiumClubMembers(club.memberIds.length),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ),
              if (isAdmin)
                Chip(
                  label: Text(AppTexts.premiumClubYouAdmin),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AppColors.amber.withValues(alpha: 0.25),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${AppTexts.premiumClubAdmin}: $adminName',
            style: TextStyle(color: HomePageTheme.inkMuted),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(actionLabel!),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: TextStyle(color: HomePageTheme.inkMuted)),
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
    final clock = TimeOfDay(hour: time.hour, minute: time.minute).format(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.schedule_rounded),
      title: Text('$day · $clock'),
      subtitle: time.label.trim().isEmpty ? null : Text(time.label.trim()),
      trailing: isAdmin
          ? IconButton(
              icon: const Icon(Icons.close),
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
          : null,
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

class _PickSuggestionSheet extends StatefulWidget {
  const _PickSuggestionSheet();

  @override
  State<_PickSuggestionSheet> createState() => _PickSuggestionSheetState();
}

class _PickSuggestionSheetState extends State<_PickSuggestionSheet> {
  @override
  void initState() {
    super.initState();
    final fav = context.read<FavBloc>();
    if (fav.state.favListEoisodes.isEmpty) {
      fav.add(GetAllFav());
    }
  }

  EpisodeModel? _nowPlaying() {
    final item = audioHandler.mediaItem.value;
    if (item == null) return null;
    final uuid = (item.extras?['uuid'] as String? ?? '').trim();
    final mediaUrl = OfflinePlayback.remoteUrlOf(item).trim();
    if (uuid.isEmpty || mediaUrl.isEmpty) return null;
    final contentTypeName = item.extras?['contentType'] as String?;
    var contentType = ContentType.podcast;
    if (contentTypeName != null) {
      for (final t in ContentType.values) {
        if (t.name == contentTypeName) {
          contentType = t;
          break;
        }
      }
    }
    return EpisodeModel(
      uuid: uuid,
      title: item.title,
      description: item.displayDescription ?? '',
      mediaUrl: mediaUrl,
      imageUrl: item.artUri?.toString() ?? '',
      source: item.extras?['source'] as String?,
      userId: item.extras?['userId'] as String?,
      contentType: contentType,
      podcastName: (item.extras?['podcastName'] as String? ?? item.album ?? '')
          .trim(),
    );
  }

  List<EpisodeModel> _fromFavs(List<FavModel> favs) {
    final seen = <String>{};
    final episodes = <EpisodeModel>[];
    void add(EpisodeModel episode) {
      if (!episode.hasPlayableMedia || !seen.add(episode.uuid)) return;
      episodes.add(episode);
    }

    for (final fav in favs) {
      for (final episode in fav.podcastSeries) {
        add(episode);
      }
      add(
        EpisodeModel(
          uuid: fav.uuid ?? '',
          title: fav.subtitle ?? '',
          description: fav.description ?? '',
          mediaUrl: fav.audioUrl ?? '',
          imageUrl: fav.imageUrl ?? '',
          source: fav.source,
          userId: fav.seriesId,
          contentType:
              (fav.audioUrl?.contains('youtube') == true ||
                  fav.audioUrl?.contains('youtu.be') == true)
              ? ContentType.youtube
              : ContentType.audio,
        ),
      );
    }
    return episodes;
  }

  @override
  Widget build(BuildContext context) {
    final nowPlaying = _nowPlaying();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: BlocBuilder<FavBloc, FavState>(
          builder: (context, state) {
            final episodes = _fromFavs(state.favListEoisodes);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppTexts.premiumClubPickEpisode,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (nowPlaying != null)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: HomePageTheme.surfaceMuted,
                    leading: const Icon(Icons.play_circle_fill_rounded),
                    title: Text(AppTexts.premiumClubFromNowPlaying),
                    subtitle: Text(nowPlaying.title),
                    onTap: () => Navigator.pop(context, nowPlaying),
                  ),
                if (episodes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      AppTexts.premiumClubNoFavorites,
                      style: TextStyle(color: HomePageTheme.inkMuted),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: episodes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final episode = episodes[index];
                        return ListTile(
                          title: Text(episode.title),
                          subtitle: Text(
                            episode.podcastName.isEmpty
                                ? (episode.source ?? '')
                                : episode.podcastName,
                          ),
                          onTap: () => Navigator.pop(context, episode),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
