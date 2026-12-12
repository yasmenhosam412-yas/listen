import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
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
  final _search = TextEditingController();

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

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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

  String _when(int ms) {
    if (ms <= 0) return '';
    return DateFormat.yMMMd(context.locale.toString()).format(
      DateTime.fromMillisecondsSinceEpoch(ms),
    );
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

  Future<bool> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppTexts.delete),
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
    return ok == true;
  }

  Future<void> _editEpisodeNote(ListenerNote note) async {
    final next = await showDialog<String>(
      context: context,
      builder: (_) => _NoteEditorDialog(initial: note.body),
    );
    if (next == null) return;
    await _notes.save(
      note.episodeId,
      next,
      episodeTitle: note.episodeTitle,
      mediaUrl: note.mediaUrl,
      imageUrl: note.imageUrl,
      source: note.source,
      podcastName: note.podcastName,
    );
    await _reload();
  }

  List<_NoteGroup> _noteGroups(String query) {
    final groups = <String, _NoteGroup>{};
    for (final note in _episodeNotes) {
      final group = groups.putIfAbsent(
        note.episodeId,
        () => _NoteGroup.fromNote(note, _title),
      );
      group.episodeNote = note;
      if (note.updatedAtMs > group.latestMs) group.latestMs = note.updatedAtMs;
    }
    for (final note in _timedNotes) {
      final group = groups.putIfAbsent(
        note.episodeId,
        () => _NoteGroup.fromTimed(note, _title),
      );
      group.pins.add(note);
      if (note.createdAtMs > group.latestMs) group.latestMs = note.createdAtMs;
    }
    final needle = query.trim().toLowerCase();
    final items = groups.values.where((group) {
      if (needle.isEmpty) return true;
      final haystack = [
        group.title,
        group.podcastName,
        group.episodeNote?.body ?? '',
        for (final pin in group.pins) pin.body,
      ].join('\n').toLowerCase();
      return haystack.contains(needle);
    }).toList()
      ..sort((a, b) => b.latestMs.compareTo(a.latestMs));
    for (final group in items) {
      group.pins.sort((a, b) => a.positionMs.compareTo(b.positionMs));
    }
    return items;
  }

  List<_MomentGroup> _momentGroups(String query) {
    final groups = <String, _MomentGroup>{};
    for (final mark in _moments) {
      final group = groups.putIfAbsent(
        mark.episodeId,
        () => _MomentGroup(
          episodeId: mark.episodeId,
          title: _title(
            episodeTitle: mark.episodeTitle,
            podcastName: mark.podcastName,
          ),
          podcastName: mark.podcastName,
          mediaUrl: mark.mediaUrl,
          imageUrl: mark.imageUrl,
          source: mark.source,
        ),
      );
      group.marks.add(mark);
    }
    final needle = query.trim().toLowerCase();
    final items = groups.values.where((group) {
      if (needle.isEmpty) return true;
      final haystack = [
        group.title,
        group.podcastName,
        for (final mark in group.marks) mark.label,
      ].join('\n').toLowerCase();
      return haystack.contains(needle);
    }).toList();
    for (final group in items) {
      group.marks.sort((a, b) => a.positionMs.compareTo(b.positionMs));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text;
    final noteGroups = _isNotes ? _noteGroups(query) : const <_NoteGroup>[];
    final momentGroups = _isNotes ? const <_MomentGroup>[] : _momentGroups(query);
    final hasAny = _isNotes
        ? (_episodeNotes.isNotEmpty || _timedNotes.isNotEmpty)
        : _moments.isNotEmpty;
    final visibleEmpty = _isNotes ? noteGroups.isEmpty : momentGroups.isEmpty;

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          backgroundColor: HomePageTheme.canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          title: Text(
            _isNotes ? AppTexts.premiumListenerNotes : AppTexts.premiumMoments,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ),
        body: _loading
            ? Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : !hasAny
                ? _EmptyLibrary(
                    icon: _isNotes
                        ? Icons.edit_note_rounded
                        : Icons.bookmark_rounded,
                    title: _isNotes
                        ? AppTexts.premiumNotesEmpty
                        : AppTexts.premiumMomentsEmpty,
                    subtitle: _isNotes
                        ? AppTexts.premiumNotesTile
                        : AppTexts.premiumMomentsTile,
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          style: TextStyle(color: HomePageTheme.inkPrimary),
                          decoration: InputDecoration(
                            hintText: AppTexts.search,
                            hintStyle: TextStyle(color: HomePageTheme.inkMuted),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: HomePageTheme.inkMuted,
                            ),
                            suffixIcon: query.trim().isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _search.clear();
                                      setState(() {});
                                    },
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: HomePageTheme.inkMuted,
                                    ),
                                  ),
                            filled: true,
                            fillColor: HomePageTheme.surface,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: HomePageTheme.hairline,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: HomePageTheme.hairline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                      if (_isNotes)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(
                            children: [
                              _CountChip(
                                icon: Icons.notes_rounded,
                                count: _episodeNotes.length,
                              ),
                              const SizedBox(width: 8),
                              _CountChip(
                                icon: Icons.push_pin_outlined,
                                count: _timedNotes.length,
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: visibleEmpty
                            ? _EmptyLibrary(
                                icon: Icons.search_off_rounded,
                                title: AppTexts.search,
                                subtitle: AppTexts.searchResults,
                              )
                            : ListView(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                                children: [
                                  if (_isNotes)
                                    for (final group in noteGroups)
                                      _NoteCard(
                                        group: group,
                                        whenLabel: _when(group.latestMs),
                                        formatTime: _fmt,
                                        onPlay: (positionMs) => _play(
                                          uuid: group.episodeId,
                                          title: group.title,
                                          mediaUrl: group.mediaUrl,
                                          imageUrl: group.imageUrl,
                                          source: group.source,
                                          podcastName: group.podcastName,
                                          positionMs: positionMs,
                                        ),
                                        onEdit: group.episodeNote == null
                                            ? null
                                            : () => _editEpisodeNote(
                                                  group.episodeNote!,
                                                ),
                                        onDeleteEpisode: group.episodeNote == null
                                            ? null
                                            : () async {
                                                if (!await _confirmDelete()) {
                                                  return;
                                                }
                                                await _notes.delete(
                                                  group.episodeId,
                                                );
                                                await _reload();
                                              },
                                        onDeletePin: (note) async {
                                          if (!await _confirmDelete()) return;
                                          await _timed.remove(note);
                                          await _reload();
                                        },
                                      )
                                  else
                                    for (final group in momentGroups)
                                      _MomentCard(
                                        group: group,
                                        formatTime: _fmt,
                                        onPlay: (mark) => _play(
                                          uuid: group.episodeId,
                                          title: group.title,
                                          mediaUrl: group.mediaUrl,
                                          imageUrl: group.imageUrl,
                                          source: group.source,
                                          podcastName: group.podcastName,
                                          positionMs: mark.positionMs,
                                        ),
                                        onDelete: (mark) async {
                                          if (!await _confirmDelete()) return;
                                          await _marks.remove(mark);
                                          await _reload();
                                        },
                                      ),
                                ],
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _NoteGroup {
  _NoteGroup({
    required this.episodeId,
    required this.title,
    required this.podcastName,
    required this.mediaUrl,
    required this.imageUrl,
    required this.source,
  });

  final String episodeId;
  final String title;
  String podcastName;
  String mediaUrl;
  String imageUrl;
  String source;
  ListenerNote? episodeNote;
  final List<TimestampedNote> pins = [];
  int latestMs = 0;

  factory _NoteGroup.fromNote(
    ListenerNote note,
    String Function({required String episodeTitle, required String podcastName})
        titleOf,
  ) {
    return _NoteGroup(
      episodeId: note.episodeId,
      title: titleOf(
        episodeTitle: note.episodeTitle,
        podcastName: note.podcastName,
      ),
      podcastName: note.podcastName,
      mediaUrl: note.mediaUrl,
      imageUrl: note.imageUrl,
      source: note.source,
    );
  }

  factory _NoteGroup.fromTimed(
    TimestampedNote note,
    String Function({required String episodeTitle, required String podcastName})
        titleOf,
  ) {
    return _NoteGroup(
      episodeId: note.episodeId,
      title: titleOf(
        episodeTitle: note.episodeTitle,
        podcastName: note.podcastName,
      ),
      podcastName: note.podcastName,
      mediaUrl: note.mediaUrl,
      imageUrl: note.imageUrl,
      source: note.source,
    );
  }
}

class _MomentGroup {
  _MomentGroup({
    required this.episodeId,
    required this.title,
    required this.podcastName,
    required this.mediaUrl,
    required this.imageUrl,
    required this.source,
  });

  final String episodeId;
  final String title;
  final String podcastName;
  final String mediaUrl;
  final String imageUrl;
  final String source;
  final List<ChapterMark> marks = [];
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(icon, size: 34, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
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

class _CountChip extends StatelessWidget {
  const _CountChip({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.group,
    required this.whenLabel,
    required this.formatTime,
    required this.onPlay,
    required this.onEdit,
    required this.onDeleteEpisode,
    required this.onDeletePin,
  });

  final _NoteGroup group;
  final String whenLabel;
  final String Function(int ms) formatTime;
  final void Function(int positionMs) onPlay;
  final VoidCallback? onEdit;
  final Future<void> Function()? onDeleteEpisode;
  final Future<void> Function(TimestampedNote note) onDeletePin;

  @override
  Widget build(BuildContext context) {
    final note = group.episodeNote;
    final show = group.podcastName.trim().isNotEmpty
        ? group.podcastName.trim()
        : group.source.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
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
                _Artwork(url: group.imageUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      if (show.isNotEmpty || whenLabel.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (show.isNotEmpty) show,
                            if (whenLabel.isNotEmpty) whenLabel,
                          ].join(' · '),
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
                IconButton(
                  tooltip: AppTexts.homePlayNow,
                  onPressed: () => onPlay(0),
                  icon: Icon(
                    Icons.play_circle_fill_rounded,
                    size: 34,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: 10),
              Material(
                color: HomePageTheme.canvas,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            note.body,
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                        ),
                        if (onDeleteEpisode != null)
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: HomePageTheme.inkMuted,
                            ),
                            onPressed: () => onDeleteEpisode!(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (group.pins.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final pin in group.pins)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: HomePageTheme.canvas,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => onPlay(pin.positionMs),
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          8,
                          8,
                          2,
                          8,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                formatTime(pin.positionMs),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                pin.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.3,
                                  color: HomePageTheme.inkPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: HomePageTheme.inkMuted,
                              ),
                              onPressed: () => onDeletePin(pin),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MomentCard extends StatelessWidget {
  const _MomentCard({
    required this.group,
    required this.formatTime,
    required this.onPlay,
    required this.onDelete,
  });

  final _MomentGroup group;
  final String Function(int ms) formatTime;
  final void Function(ChapterMark mark) onPlay;
  final Future<void> Function(ChapterMark mark) onDelete;

  @override
  Widget build(BuildContext context) {
    final show = group.podcastName.trim().isNotEmpty
        ? group.podcastName.trim()
        : group.source.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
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
                _Artwork(url: group.imageUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      if (show.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          show,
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
              ],
            ),
            const SizedBox(height: 8),
            for (final mark in group.marks)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: HomePageTheme.canvas,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => onPlay(mark),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 2, 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              formatTime(mark.positionMs),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              mark.label.trim().isEmpty ||
                                      mark.label.trim() ==
                                          formatTime(mark.positionMs)
                                  ? AppTexts.premiumMoments
                                  : mark.label.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: HomePageTheme.inkPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.primary,
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: HomePageTheme.inkMuted,
                            ),
                            onPressed: () => onDelete(mark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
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
      color: AppColors.primary.withValues(alpha: 0.12),
      child: Icon(Icons.podcasts_rounded, color: AppColors.primary),
    );
  }
}

class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({required this.initial});

  final String initial;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppTexts.premiumListenerNotes),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 6,
        decoration: InputDecoration(
          hintText: AppTexts.premiumListenerNotesHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppTexts.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(AppTexts.saveChanges),
        ),
      ],
    );
  }
}
