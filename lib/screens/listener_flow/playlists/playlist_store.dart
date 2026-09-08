import 'dart:convert';

import 'package:liste/screens/listener_flow/playlists/playlist_models.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class PlaylistStore {
  static const _key = 'rawi_listener_playlists';

  Future<List<ListenerPlaylist>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    return raw
        .map((s) {
          try {
            return ListenerPlaylist.fromMap(
              Map<String, dynamic>.from(jsonDecode(s) as Map),
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<ListenerPlaylist>()
        .toList();
  }

  Future<ListenerPlaylist> create(String title) async {
    final list = await getAll();
    final playlist = ListenerPlaylist(
      id: const Uuid().v4(),
      title: title.trim().isEmpty ? 'Playlist' : title.trim(),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    list.insert(0, playlist);
    await _save(list);
    return playlist;
  }

  Future<void> rename(String id, String title) async {
    final list = await getAll();
    final next = [
      for (final p in list)
        if (p.id == id) p.copyWith(title: title.trim()) else p,
    ];
    await _save(next);
  }

  Future<void> delete(String id) async {
    final list = await getAll();
    await _save(list.where((p) => p.id != id).toList());
  }

  Future<void> addEpisode(String id, EpisodeModel episode) async {
    final list = await getAll();
    final next = <ListenerPlaylist>[];
    for (final p in list) {
      if (p.id != id) {
        next.add(p);
        continue;
      }
      final episodes = [...p.episodes];
      episodes.removeWhere((e) => e.uuid == episode.uuid);
      episodes.add(episode);
      next.add(p.copyWith(episodes: episodes));
    }
    await _save(next);
  }

  Future<void> removeEpisode(String id, String uuid) async {
    final list = await getAll();
    final next = [
      for (final p in list)
        if (p.id == id)
          p.copyWith(
            episodes: p.episodes.where((e) => e.uuid != uuid).toList(),
          )
        else
          p,
    ];
    await _save(next);
  }

  Future<void> _save(List<ListenerPlaylist> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      list.map((p) => jsonEncode(p.toMap())).toList(),
    );
  }
}
