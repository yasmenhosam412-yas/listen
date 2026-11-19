import 'package:flutter/material.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/listener_notes/listener_notes_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> openListenerNotesLibrary(
  BuildContext context, {
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
}) async {
  if (!PremiumAccess.guardListenerCore(
    context,
    toast: AppTexts.premiumFeatureLocked,
  )) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ListenerLibraryScreen(
        kind: ListenerLibraryKind.notes,
        onPlay: onPlay,
      ),
    ),
  );
}

Future<void> openSavedMomentsLibrary(
  BuildContext context, {
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
}) async {
  if (!PremiumAccess.guardListenerCore(
    context,
    toast: AppTexts.premiumFeatureLocked,
  )) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ListenerLibraryScreen(
        kind: ListenerLibraryKind.moments,
        onPlay: onPlay,
      ),
    ),
  );
}

enum ListenerLibraryKind { notes, moments }

class ListenerLibraryScreen extends StatefulWidget {
  const ListenerLibraryScreen({
    super.key,
    required this.kind,
    required this.onPlay,
  });

  final ListenerLibraryKind kind;
  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;

  @override
  State<ListenerLibraryScreen> createState() => _ListenerLibraryScreenState();
}

class _ListenerLibraryScreenState extends State<ListenerLibraryScreen> {
  final _notes = ListenerNotesStore();
  final _timed = TimestampedNotesStore();
  final _marks = ChapterMarksStore();

  List<ListenerNote> _episodeNotes = [];
  List<TimestampedNote> _timedNotes = [];
  List<ChapterMark> _moments = [];
  bool _loading = true;

  bool get _isNotes => widget.kind == ListenerLibraryKind.notes;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    if (_isNotes) {
      final episodeNotes = await _notes.listAll();
      final timedNotes = await _timed.listAll();
      if (!mounted) return;
      setState(() {
        _episodeNotes = episodeNotes;
        _timedNotes = timedNotes;
        _loading = false;
      });
      return;
    }
    final moments = await _marks.listAll();
    if (!mounted) return;
    setState(() {
      _moments = moments;
      _loading = false;
    });
  }

  String _fmt(int ms) {
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  String _title({
    required String episodeTitle,
    required String podcastName,
  }) {
    if (episodeTitle.trim().isNotEmpty) return episodeTitle.trim();
    if (podcastName.trim().isNotEmpty) return podcastName.trim();
    return AppTexts.premiumNotesUntitled;
  }

  void _play({
    required String uuid,
    required String title,
    required String mediaUrl,
    required String imageUrl,
    required String source,
    required String podcastName,
    int positionMs = 0,
  }) {
    if (uuid.trim().isEmpty || mediaUrl.trim().isEmpty) {
      Toasts.displayToast(AppTexts.premiumNotesNeedPlayer);
      return;
    }
    final episode = EpisodeModel(
      uuid: uuid,
      title: title,
      description: '',
      mediaUrl: mediaUrl,
      imageUrl: imageUrl,
      source: source,
      podcastName: podcastName,
    );
    final navigator = Navigator.of(context);
    widget.onPlay(episode, Duration(milliseconds: positionMs), [episode]);
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final empty = _isNotes
        ? (_episodeNotes.isEmpty && _timedNotes.isEmpty)
        : _moments.isEmpty;
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          title: Text(
            _isNotes ? AppTexts.premiumListenerNotes : AppTexts.premiumMoments,
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : empty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _isNotes
                            ? AppTexts.premiumNotesEmpty
                            : AppTexts.premiumMomentsEmpty,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: HomePageTheme.inkMuted),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      if (_isNotes) ...[
                        for (final note in _episodeNotes)
                          _LibraryTile(
                            icon: Icons.notes_rounded,
                            title: _title(
                              episodeTitle: note.episodeTitle,
                              podcastName: note.podcastName,
                            ),
                            subtitle: note.body,
                            onTap: () => _play(
                              uuid: note.episodeId,
                              title: _title(
                                episodeTitle: note.episodeTitle,
                                podcastName: note.podcastName,
                              ),
                              mediaUrl: note.mediaUrl,
                              imageUrl: note.imageUrl,
                              source: note.source,
                              podcastName: note.podcastName,
                            ),
                            onDelete: () async {
                              await _notes.delete(note.episodeId);
                              await _reload();
                            },
                          ),
                        for (final note in _timedNotes)
                          _LibraryTile(
                            icon: Icons.push_pin_outlined,
                            title: _title(
                              episodeTitle: note.episodeTitle,
                              podcastName: note.podcastName,
                            ),
                            subtitle: '${_fmt(note.positionMs)} · ${note.body}',
                            onTap: () => _play(
                              uuid: note.episodeId,
                              title: _title(
                                episodeTitle: note.episodeTitle,
                                podcastName: note.podcastName,
                              ),
                              mediaUrl: note.mediaUrl,
                              imageUrl: note.imageUrl,
                              source: note.source,
                              podcastName: note.podcastName,
                              positionMs: note.positionMs,
                            ),
                            onDelete: () async {
                              await _timed.remove(note);
                              await _reload();
                            },
                          ),
                      ] else
                        for (final mark in _moments)
                          _LibraryTile(
                            icon: Icons.bookmark_rounded,
                            title: _title(
                              episodeTitle: mark.episodeTitle,
                              podcastName: mark.podcastName,
                            ),
                            subtitle: mark.label.trim().isEmpty
                                ? _fmt(mark.positionMs)
                                : '${_fmt(mark.positionMs)} · ${mark.label}',
                            onTap: () => _play(
                              uuid: mark.episodeId,
                              title: _title(
                                episodeTitle: mark.episodeTitle,
                                podcastName: mark.podcastName,
                              ),
                              mediaUrl: mark.mediaUrl,
                              imageUrl: mark.imageUrl,
                              source: mark.source,
                              podcastName: mark.podcastName,
                              positionMs: mark.positionMs,
                            ),
                            onDelete: () async {
                              await _marks.remove(mark);
                              await _reload();
                            },
                          ),
                    ],
                  ),
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onDelete,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        tileColor: HomePageTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(icon),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: onTap,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () async => onDelete(),
        ),
      ),
    );
  }
}
