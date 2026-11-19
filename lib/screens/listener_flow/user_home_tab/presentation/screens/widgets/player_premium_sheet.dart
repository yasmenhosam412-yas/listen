import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/widgets/coach_points_burst.dart';
import 'package:liste/core/global/premium_player_cubit.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/listener_notes/listener_notes_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:liste/core/utils/episode_share.dart';

Future<void> showPlayerPremiumSheet(
  BuildContext context, {
  required EpisodeModel episode,
}) {
  final unlocked = PremiumAccess.isPremium(context);
  CoachCubit? coachCubit;
  try {
    coachCubit = context.read<CoachCubit>();
  } catch (_) {}

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) {
      final Widget sheet = unlocked
          ? _PlayerPremiumSheet(episode: episode)
          : const _ListenPlusLockedPreview();
      if (coachCubit == null) return sheet;
      return BlocProvider<CoachCubit>.value(
        value: coachCubit,
        child: sheet,
      );
    },
  );
}

class _ListenPlusLockedPreview extends StatelessWidget {
  const _ListenPlusLockedPreview();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppTexts.premiumListenPlusPreview,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppTexts.premiumListenPlusLockedHint,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(AppTexts.premiumSkipSilence),
              subtitle: Text(AppTexts.premiumSkipSilenceDetail),
              value: false,
              onChanged: null,
              secondary: const Icon(Icons.lock_rounded, size: 18),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(AppTexts.premiumNormalize),
              subtitle: Text(AppTexts.premiumNormalizeDetail),
              value: false,
              onChanged: null,
              secondary: const Icon(Icons.lock_rounded, size: 18),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(AppTexts.premiumCrossfade),
              subtitle: Text(AppTexts.premiumCrossfadeDetail),
              value: false,
              onChanged: null,
              secondary: const Icon(Icons.lock_rounded, size: 18),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                PremiumAccess.openPaywall(context);
              },
              child: Text(AppTexts.premiumCta),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerPremiumSheet extends StatefulWidget {
  const _PlayerPremiumSheet({required this.episode});

  final EpisodeModel episode;

  @override
  State<_PlayerPremiumSheet> createState() => _PlayerPremiumSheetState();
}

class _PlayerPremiumSheetState extends State<_PlayerPremiumSheet> {
  final _notes = ListenerNotesStore();
  final _timedNotes = TimestampedNotesStore();
  final _marks = ChapterMarksStore();
  final _noteController = TextEditingController();
  List<ChapterMark> _chapters = [];
  List<TimestampedNote> _pinnedNotes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final note = await _notes.get(widget.episode.uuid);
    final chapters = await _marks.forEpisode(widget.episode.uuid);
    final pinned = await _timedNotes.forEpisode(widget.episode.uuid);
    if (!mounted) return;
    _noteController.text = note?.body ?? '';
    setState(() {
      _chapters = chapters;
      _pinnedNotes = pinned;
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  Future<void> _pinNoteAtCurrentTime() async {
    final pos = audioHandler.player.position;
    final body = await showDialog<String>(
      context: context,
      builder: (_) => _PinNoteDialog(initialText: _noteController.text.trim()),
    );
    if (body == null || body.isEmpty || !mounted) return;
    await _timedNotes.add(
      TimestampedNote(
        episodeId: widget.episode.uuid,
        positionMs: pos.inMilliseconds,
        body: body,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        episodeTitle: widget.episode.title,
        mediaUrl: widget.episode.mediaUrl,
        imageUrl: widget.episode.imageUrl,
        source: widget.episode.source ?? '',
        podcastName: widget.episode.podcastName,
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PremiumPlayerCubit>();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppTexts.premiumListeningTools,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(AppTexts.premiumSkipSilence),
                subtitle: Text(AppTexts.premiumSkipSilenceDetail),
                value: player.state.skipSilence,
                onChanged: (v) => player.setSkipSilence(v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(AppTexts.premiumNormalize),
                subtitle: Text(AppTexts.premiumNormalizeDetail),
                value: player.state.normalizeVolume,
                onChanged: (v) => player.setNormalizeVolume(v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(AppTexts.premiumCrossfade),
                subtitle: Text(AppTexts.premiumCrossfadeDetail),
                value: player.state.crossfade,
                onChanged: (v) => player.setCrossfade(v),
              ),
              const Divider(),
              Text(
                AppTexts.premiumChapters,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final pos = audioHandler.player.position;
                  await _marks.add(
                    ChapterMark(
                      episodeId: widget.episode.uuid,
                      positionMs: pos.inMilliseconds,
                      label: _fmt(pos),
                      episodeTitle: widget.episode.title,
                      mediaUrl: widget.episode.mediaUrl,
                      imageUrl: widget.episode.imageUrl,
                      source: widget.episode.source ?? '',
                      podcastName: widget.episode.podcastName,
                    ),
                  );
                  await _load();
                },
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text(AppTexts.premiumChapterAdd),
              ),
              for (final mark in _chapters)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmark_rounded),
                  title: Text(mark.label),
                  onTap: () => audioHandler.seek(
                    Duration(milliseconds: mark.positionMs),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      await _marks.remove(mark);
                      await _load();
                    },
                  ),
                ),
              const Divider(),
              Text(
                AppTexts.premiumListenerNotes,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: AppTexts.premiumListenerNotesHint,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final text = _noteController.text.trim();
                  if (text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppTexts.coachReflectionEmpty)),
                    );
                    return;
                  }
                  final messenger = ScaffoldMessenger.of(context);
                  final episodeId = widget.episode.uuid;
                  await _notes.save(
                    episodeId,
                    text,
                    episodeTitle: widget.episode.title,
                    mediaUrl: widget.episode.mediaUrl,
                    imageUrl: widget.episode.imageUrl,
                    source: widget.episode.source ?? '',
                    podcastName: widget.episode.podcastName,
                  );
                  if (!mounted) return;
                  final earned = await awardAndAnimateCoachNotePoints(
                    this.context,
                    episodeId: episodeId,
                  );
                  if (!mounted) return;
                  if (!earned) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(AppTexts.premiumNoteSaved)),
                    );
                  }
                },
                child: Text(AppTexts.saveChanges),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _pinNoteAtCurrentTime,
                icon: const Icon(Icons.push_pin_outlined),
                label: Text(AppTexts.premiumNotePin),
              ),
              for (final note in _pinnedNotes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.edit_note_rounded),
                  title: Text(note.body),
                  subtitle: Text(_fmt(Duration(milliseconds: note.positionMs))),
                  onTap: () => audioHandler.seek(
                    Duration(milliseconds: note.positionMs),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      await _timedNotes.remove(note);
                      await _load();
                    },
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  final pos = audioHandler.player.position;
                  final end = pos + const Duration(seconds: 30);
                  Share.share(
                    '${widget.episode.title}\n${_fmt(pos)} – ${_fmt(end)}\n${EpisodeShare.urlFor(widget.episode)}',
                  );
                },
                icon: const Icon(Icons.content_cut_rounded),
                label: Text(AppTexts.premiumClipShare),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinNoteDialog extends StatefulWidget {
  const _PinNoteDialog({this.initialText = ''});

  final String initialText;

  @override
  State<_PinNoteDialog> createState() => _PinNoteDialogState();
}

class _PinNoteDialogState extends State<_PinNoteDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppTexts.premiumNotePin),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 4,
        decoration: InputDecoration(hintText: AppTexts.premiumNotePinHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppTexts.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(AppTexts.saveChanges),
        ),
      ],
    );
  }
}
