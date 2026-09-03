import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class RssCacheManager {
  static const _keyPrefix = 'rss_cache_';
  static final RssCacheManager _instance = RssCacheManager._internal();
  factory RssCacheManager() => _instance;
  RssCacheManager._internal();

  Future<void> cachePodcastEpisodes(String url, List<PodcastEpisodePublishModel> episodes) async {
    final prefs = await SharedPreferences.getInstance();
    final data = episodes.map((e) => e.toJson()).toList();
    await prefs.setString('$_keyPrefix$url', jsonEncode(data));
  }

  Future<List<PodcastEpisodePublishModel>?> getCachedPodcastEpisodes(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('$_keyPrefix$url');
    if (jsonString == null) return null;

    final List<dynamic> data = jsonDecode(jsonString);
    return data.map((e) => PodcastEpisodePublishModel.fromJson(e)).toList();
  }

  Future<void> cacheEpisodeModels(String url, List<EpisodeModel> episodes) async {
    final prefs = await SharedPreferences.getInstance();
    final data = episodes.map((e) => e.toJson()).toList();
    await prefs.setString('$_keyPrefix$url', jsonEncode(data));
  }

  Future<List<EpisodeModel>?> getCachedEpisodeModels(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('$_keyPrefix$url');
    if (jsonString == null) return null;

    final List<dynamic> data = jsonDecode(jsonString);
    return data.map((e) => EpisodeModel.fromJson(e)).toList();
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
}
