import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class RssCacheManager {
  static const _keyPrefix = 'rss_cache_';
  static const Duration ttl = Duration(hours: 12);
  static final RssCacheManager _instance = RssCacheManager._internal();
  factory RssCacheManager() => _instance;
  RssCacheManager._internal();

  Future<void> cachePodcastEpisodes(String url, List<PodcastEpisodePublishModel> episodes) async {
    final prefs = await SharedPreferences.getInstance();
    final data = episodes.map((e) => e.toJson()).toList();
    await prefs.setString('$_keyPrefix$url', _encode(data));
  }

  Future<List<PodcastEpisodePublishModel>?> getCachedPodcastEpisodes(String url) async {
    final list = await _readList(url);
    if (list == null) return null;
    return list.map((e) => PodcastEpisodePublishModel.fromJson(e)).toList();
  }

  Future<void> cacheEpisodeModels(String url, List<EpisodeModel> episodes) async {
    final prefs = await SharedPreferences.getInstance();
    final data = episodes.map((e) => e.toJson()).toList();
    await prefs.setString('$_keyPrefix$url', _encode(data));
  }

  Future<List<EpisodeModel>?> getCachedEpisodeModels(String url) async {
    final list = await _readList(url);
    if (list == null) return null;
    return list.map((e) => EpisodeModel.fromJson(e)).toList();
  }

  Future<bool> isFresh(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('$_keyPrefix$url');
    if (jsonString == null || jsonString.isEmpty) return false;
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is Map && decoded['cachedAt'] is num) {
        final at = DateTime.fromMillisecondsSinceEpoch(
          (decoded['cachedAt'] as num).toInt(),
        );
        return DateTime.now().difference(at) < ttl;
      }
      // Legacy list-only entries are treated as stale so they get a TTL wrap.
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearCache(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_keyPrefix$url');
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith(_keyPrefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }

  String _encode(List<dynamic> episodes) {
    return jsonEncode({
      'cachedAt': DateTime.now().millisecondsSinceEpoch,
      'episodes': episodes,
    });
  }

  Future<List<Map<String, dynamic>>?> _readList(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('$_keyPrefix$url');
    if (jsonString == null) return null;

    final decoded = jsonDecode(jsonString);
    final raw = decoded is Map ? decoded['episodes'] : decoded;
    if (raw is! List) return null;
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}
