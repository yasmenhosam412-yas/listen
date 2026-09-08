import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/playlists/playlist_models.dart';
import 'package:liste/screens/listener_flow/playlists/playlist_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> openPlaylistsScreen(
  BuildContext context, {
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumPlaylistsLocked)) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PlaylistsScreen(onPlay: onPlay),
    ),
  );
}

void playListenerPlaylist(
  BuildContext context, {
  required List<EpisodeModel> episodes,
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
  EpisodeModel? from,
}) {
  final queue = episodes.where((e) => e.hasPlayableMedia).toList();
  if (queue.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppTexts.premiumPlaylistEmptyDetail)),
    );
    return;
  }
  var startIndex = 0;
  if (from != null) {
    final index = queue.indexWhere((e) => e.uuid == from.uuid);
    if (index >= 0) startIndex = index;
  }
  final ordered = startIndex <= 0
      ? queue
      : [...queue.sublist(startIndex), ...queue.sublist(0, startIndex)];
  HapticFeedback.mediumImpact();
  final navigator = Navigator.of(context);
  onPlay(ordered.first, Duration.zero, ordered);
  navigator.popUntil((route) => route.isFirst);
}

Future<String?> promptPlaylistTitle(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => const _PlaylistTitleDialog(),
  );
}

class _PlaylistTitleDialog extends StatefulWidget {
  const _PlaylistTitleDialog();

  @override
  State<_PlaylistTitleDialog> createState() => _PlaylistTitleDialogState();
}

class _PlaylistTitleDialogState extends State<_PlaylistTitleDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppTexts.premiumPlaylistNew),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: AppTexts.premiumPlaylistNameHint),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppTexts.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(AppTexts.saveDraft),
        ),
      ],
    );
  }
}

class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({super.key, required this.onPlay});

  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;

  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  final _store = PlaylistStore();
  List<ListenerPlaylist> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final items = await _store.getAll();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          title: Text(AppTexts.premiumPlaylists),
          actions: [
            IconButton(
              onPressed: () async {
                final title = await promptPlaylistTitle(context);
                if (title == null || title.isEmpty) return;
                await _store.create(title);
                await _reload();
              },
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        AppTexts.premiumPlaylistsEmpty,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: HomePageTheme.inkMuted),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final playlist = _items[index];
                      final canPlay = playlist.episodes.any(
                        (e) => e.hasPlayableMedia,
                      );
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        tileColor: HomePageTheme.surface,
                        leading: const Icon(Icons.queue_music_rounded),
                        title: Text(playlist.title),
                        subtitle: Text(
                          AppTexts.premiumPlaylistCount(playlist.episodes.length),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: AppTexts.homePlayNow,
                              icon: Icon(
                                Icons.play_circle_fill_rounded,
                                size: 32,
                                color: canPlay
                                    ? AppColors.amberTwo
                                    : HomePageTheme.inkMuted,
                              ),
                              onPressed: canPlay
                                  ? () => playListenerPlaylist(
                                      context,
                                      episodes: playlist.episodes,
                                      onPlay: widget.onPlay,
                                    )
                                  : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () async {
                                await _store.delete(playlist.id);
                                await _reload();
                              },
                            ),
                          ],
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _PlaylistDetailPage(
                                playlist: playlist,
                                store: _store,
                                onPlay: widget.onPlay,
                              ),
                            ),
                          );
                          await _reload();
                        },
                      );
                    },
                  ),
      ),
    );
  }
}

class _PlaylistDetailPage extends StatefulWidget {
  const _PlaylistDetailPage({
    required this.playlist,
    required this.store,
    required this.onPlay,
  });

  final ListenerPlaylist playlist;
  final PlaylistStore store;
  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;

  @override
  State<_PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<_PlaylistDetailPage> {
  late List<EpisodeModel> _episodes;

  @override
  void initState() {
    super.initState();
    _episodes = List<EpisodeModel>.from(widget.playlist.episodes);
  }

  Future<void> _reload() async {
    final all = await widget.store.getAll();
    if (!mounted) return;
    final match = all.where((p) => p.id == widget.playlist.id);
    setState(() {
      _episodes = match.isEmpty
          ? const []
          : List<EpisodeModel>.from(match.first.episodes);
    });
  }

  void _play({EpisodeModel? from}) {
    playListenerPlaylist(
      context,
      episodes: _episodes,
      onPlay: widget.onPlay,
      from: from,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPlay = _episodes.any((e) => e.hasPlayableMedia);
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          title: Text(widget.playlist.title),
          actions: [
            IconButton(
              tooltip: AppTexts.homePlayNow,
              onPressed: canPlay ? () => _play() : null,
              icon: const Icon(Icons.play_circle_fill_rounded),
            ),
          ],
        ),
        body: _episodes.isEmpty
            ? Center(child: Text(AppTexts.premiumPlaylistEmptyDetail))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: canPlay ? () => _play() : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.amberTwo,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(AppTexts.homePlayNow),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _episodes.length,
                      itemBuilder: (context, index) {
                        final episode = _episodes[index];
                        return ListTile(
                          leading: const Icon(Icons.play_arrow_rounded),
                          title: Text(episode.title),
                          subtitle: Text(
                            episode.podcastName.isEmpty
                                ? (episode.source ?? '')
                                : episode.podcastName,
                          ),
                          onTap: episode.hasPlayableMedia
                              ? () => _play(from: episode)
                              : null,
                          trailing: IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () async {
                              await widget.store.removeEpisode(
                                widget.playlist.id,
                                episode.uuid,
                              );
                              await _reload();
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
