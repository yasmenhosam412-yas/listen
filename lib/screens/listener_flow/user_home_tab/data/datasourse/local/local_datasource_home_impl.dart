import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

class LocalDataSourseHomeImpl extends LocalDataSourceHome {
  static const String _keyPrefix = 'last_listen_';
  static const String _historyPrefix = 'last_listen_history_';
  static const String _searchHistoryKey = 'search_history';
  static const int _historyLimit = 8;

  final Box box;

  LocalDataSourseHomeImpl(this.box);

  @override
  Future<void> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress, {
    Duration? duration,
  }) async {
    try {
      if (!lastEpisode.hasPlayableMedia || lastEpisode.title.trim().isEmpty) {
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final data = {
        'episode': lastEpisode.toLastListenJson(),
        'progress': progress.inMilliseconds,
        'duration': duration?.inMilliseconds,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      await prefs.setString('$_keyPrefix$uid', jsonEncode(data));
      await _upsertHistory(uid, lastEpisode, progress, duration: duration);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving last listen locally: $e');
      }
    }
  }

  @override
  Future<List<LastListenEntity>> removeLastListen(
    String uid,
    String episodeUuid,
  ) async {
    final existing = await _readStoredHistory(uid);
    final next = existing
        .where((e) => e.episodeModel.uuid != episodeUuid)
        .toList();
    if (next.isEmpty) {
      await clearLastListen(uid);
      return const [];
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_historyPrefix$uid',
      jsonEncode(next.map(_historyItemToMap).toList()),
    );

    final current = await getLastListen(uid);
    if (current.episodeModel.uuid == episodeUuid ||
        !current.episodeModel.hasPlayableMedia) {
      final head = next.first;
      await saveLastListen(
        uid,
        head.episodeModel,
        head.position,
        duration: head.duration,
      );
    }
    return next;
  }

  @override
  Future<LastListenEntity> getLastListen(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('$_keyPrefix$uid');

      if (jsonString == null || jsonString.isEmpty) {
        return _emptyLastListen(uid);
      }

      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final episodeData = Map<String, dynamic>.from(data['episode'] ?? {});
      final episode = EpisodeModel.fromJson(episodeData);
      if (!episode.hasPlayableMedia) {
        return _emptyLastListen(uid);
      }

      final progress = Duration(milliseconds: _asMillis(data['progress']));
      final durationMs = _asMillis(data['duration']);

      return LastListenEntity(
        uid: uid,
        episodeModel: episode,
        position: progress,
        duration: durationMs > 0 ? Duration(milliseconds: durationMs) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error retrieving last listen locally: $e');
      }
      return _emptyLastListen(uid);
    }
  }

  @override
  Future<List<LastListenEntity>> getLastListenHistory(String uid) async {
    try {
      final items = await _readStoredHistory(uid);
      if (items.isNotEmpty) return items;

      final fallback = await getLastListen(uid);
      if (fallback.episodeModel.hasPlayableMedia) {
        return [fallback];
      }
      return const [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error retrieving last listen history: $e');
      }
      return const [];
    }
  }

  Future<List<LastListenEntity>> _readStoredHistory(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_historyPrefix$uid');
    final items = <LastListenEntity>[];
    final seen = <String>{};
    if (raw == null || raw.isEmpty) return items;

    final decoded = jsonDecode(raw);
    if (decoded is! List) return items;
    for (final entry in decoded) {
      if (entry is! Map) continue;
      final item = _historyItemFromMap(
        uid,
        Map<String, dynamic>.from(entry),
      );
      if (item == null || !item.isPlayable) continue;
      if (!seen.add(item.episodeModel.uuid)) continue;
      items.add(item);
    }
    return items;
  }

  Future<void> _upsertHistory(
    String uid,
    EpisodeModel episode,
    Duration progress, {
    Duration? duration,
  }) async {
    if (!episode.hasPlayableMedia || episode.title.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final existing = await _readStoredHistory(uid);
    Duration? resolvedDuration = duration;
    for (final previous in existing) {
      if (previous.episodeModel.uuid != episode.uuid) continue;
      resolvedDuration ??= previous.duration;
      break;
    }
    final next = <LastListenEntity>[
      LastListenEntity(
        uid: uid,
        episodeModel: episode,
        position: progress,
        duration: resolvedDuration,
      ),
      ...existing.where((e) => e.episodeModel.uuid != episode.uuid),
    ];
    if (next.length > _historyLimit) {
      next.removeRange(_historyLimit, next.length);
    }
    await prefs.setString(
      '$_historyPrefix$uid',
      jsonEncode(next.map(_historyItemToMap).toList()),
    );
  }

  Map<String, dynamic> _historyItemToMap(LastListenEntity item) {
    return {
      'episode': item.episodeModel.toLastListenJson(),
      'progress': item.position.inMilliseconds,
      'duration': item.duration?.inMilliseconds,
    };
  }

  LastListenEntity? _historyItemFromMap(String uid, Map<String, dynamic> data) {
    try {
      final episodeData = Map<String, dynamic>.from(data['episode'] ?? {});
      final episode = EpisodeModel.fromJson(episodeData);
      if (!episode.hasPlayableMedia || episode.title.trim().isEmpty) {
        return null;
      }
      final progressMs = _asMillis(data['progress']);
      final durationMs = _asMillis(data['duration']);
      return LastListenEntity(
        uid: uid,
        episodeModel: episode,
        position: Duration(milliseconds: progressMs),
        duration: durationMs > 0 ? Duration(milliseconds: durationMs) : null,
      );
    } catch (_) {
      return null;
    }
  }

  static int _asMillis(dynamic value) {
    if (value is int) return value < 0 ? 0 : value;
    if (value is num) {
      final n = value.round();
      return n < 0 ? 0 : n;
    }
    return 0;
  }

  @override
  Future<void> clearLastListen(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_keyPrefix$uid');
      await prefs.remove('$_historyPrefix$uid');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing last listen locally: $e');
      }
    }
  }

  static Future<void> clearAllLastListenPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs
        .getKeys()
        .where(
          (key) =>
              key.startsWith('last_listen_') ||
              key == _searchHistoryKey ||
              key == 'search_recent_local_v1' ||
              key == 'search_results_cache_v1',
        )
        .toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
  }

  LastListenEntity _emptyLastListen(String uid) => LastListenEntity(
    uid: uid,
    episodeModel: const EpisodeModel(
      uuid: "",
      title: "",
      description: "",
      mediaUrl: "",
      imageUrl: "",
    ),
    position: Duration.zero,
  );

  static const String _cachedAtKey = '_cachedAt';

  @override
  Future<PopularContentModel?> getCachedPodcasts(String key) async {
    try {
      final data = box.get(key);

      if (data == null) return null;
      if (data is! Map) return null;
      final map = Map<String, dynamic>.from(data);
      map.remove(_cachedAtKey);
      return PopularContentModel.fromJson(map);
    } catch (e) {
      // Corrupt entry: report a miss but keep the stored data untouched.
      if (kDebugMode) print('Podcasts cache read failed for $key: $e');
      return null;
    }
  }

  @override
  Future<void> cachePodcasts(String key, PopularContentModel model) async {
    // Never overwrite saved data with an empty result.
    if (model.podcastSeries.isEmpty) return;
    final json = model.toJson();
    json[_cachedAtKey] = DateTime.now().millisecondsSinceEpoch;
    await box.put(key, json);
  }

  @override
  Future<bool> isPodcastsCacheFresh(String key, Duration ttl) {
    return _isFresh(key, ttl);
  }

  @override
  Future<List<EpisodeModel>?> getCachedEpisodes(String key) async {
    try {
      final data = box.get(key);
      if (data == null) return null;

      if (data is Map && data['episodes'] is List) {
        final list = data['episodes'] as List;
        return list
            .map((e) => EpisodeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (data is List) {
        return data
            .map((e) => EpisodeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return null;
    } catch (e) {
      // Corrupt entry: report a miss but keep the stored data untouched.
      if (kDebugMode) print('Episodes cache read failed for $key: $e');
      return null;
    }
  }

  @override
  Future<void> cacheEpisodes(String key, List<EpisodeModel> episodes) async {
    // Never overwrite saved data with an empty result.
    if (episodes.isEmpty) return;
    await box.put(key, {
      _cachedAtKey: DateTime.now().millisecondsSinceEpoch,
      'episodes': episodes.map((e) => e.toJson()).toList(),
    });
  }

  @override
  Future<bool> isEpisodesCacheFresh(String key, Duration ttl) {
    return _isFresh(key, ttl);
  }

  Future<bool> _isFresh(String key, Duration ttl) async {
    try {
      final data = box.get(key);
      if (data is! Map) return false;
      final ts = data[_cachedAtKey];
      if (ts is! num) return false;
      final at = DateTime.fromMillisecondsSinceEpoch(ts.toInt());
      return DateTime.now().difference(at) < ttl;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> saveSearchHistory(String query) async {
    if (query.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(_searchHistoryKey) ?? [];
    
    // Remove if already exists to move it to the top
    history.remove(query);
    history.insert(0, query);
    
    // Keep only last 10 searches
    if (history.length > 10) {
      history = history.sublist(0, 10);
    }
    
    await prefs.setStringList(_searchHistoryKey, history);
  }

  @override
  Future<List<String>> getSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_searchHistoryKey) ?? [];
  }

  @override
  Future<void> clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_searchHistoryKey);
  }

  @override
  Future<void> removeSearchQuery(String query) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(_searchHistoryKey) ?? [];
    history.remove(query);
    await prefs.setStringList(_searchHistoryKey, history);
  }
}
