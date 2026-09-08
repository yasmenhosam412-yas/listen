import 'package:flutter/material.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/playlists/playlist_models.dart';
import 'package:liste/screens/listener_flow/playlists/playlist_store.dart';
import 'package:liste/screens/listener_flow/playlists/playlists_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> openAddToPlaylistSheet(
  BuildContext context, {
  required EpisodeModel episode,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumPlaylistsLocked)) {
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AddToPlaylistSheet(episode: episode),
  );
}

class _AddToPlaylistSheet extends StatefulWidget {
  const _AddToPlaylistSheet({required this.episode});

  final EpisodeModel episode;

  @override
  State<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends State<_AddToPlaylistSheet> {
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

  Future<void> _create() async {
    final title = await promptPlaylistTitle(context);
    if (title == null || title.trim().isEmpty) return;
    final created = await _store.create(title);
    await _store.addEpisode(created.id, widget.episode);
    if (mounted) Navigator.pop(context);
  }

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
              AppTexts.premiumPlaylists,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_items.isEmpty)
              Text(
                AppTexts.premiumPlaylistsEmpty,
                style: TextStyle(color: HomePageTheme.inkMuted),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final playlist = _items[index];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: HomePageTheme.surfaceMuted,
                      title: Text(playlist.title),
                      subtitle: Text(
                        AppTexts.premiumPlaylistCount(playlist.episodes.length),
                      ),
                      onTap: () async {
                        await _store.addEpisode(playlist.id, widget.episode);
                        if (context.mounted) Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add_rounded),
              label: Text(AppTexts.premiumPlaylistNew),
            ),
          ],
        ),
      ),
    );
  }
}
