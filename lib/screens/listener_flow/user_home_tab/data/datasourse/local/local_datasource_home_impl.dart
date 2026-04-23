import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

class LocalDataSourseHomeImpl extends LocalDataSourceHome {
  static const String _keyPrefix = 'last_listen_';
  static const String _searchHistoryKey = 'search_history';

  final Box box;

  LocalDataSourseHomeImpl(this.box);

  @override
  Future<void> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  ) async {
    try {
      if (progress.inSeconds <= 0) return;

      final prefs = await SharedPreferences.getInstance();
      final data = {
        'episode': lastEpisode.toJson(),
        'progress': progress.inMilliseconds,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      await prefs.setString('$_keyPrefix$uid', jsonEncode(data));
      if (kDebugMode) {
        print('✅ Last listen saved LOCALLY for user $uid');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving last listen locally: $e');
      }
    }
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

      final progressMs = data['progress'] ?? 0;
      final progress = Duration(milliseconds: progressMs);

      return LastListenEntity(
        uid: uid,
        episodeModel: episode,
        position: progress,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error retrieving last listen locally: $e');
      }
      return _emptyLastListen(uid);
    }
  }

  Future<void> clearLastListen(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_keyPrefix$uid');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing last listen locally: $e');
      }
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

  @override
  Future<PopularContentModel?> getCachedPodcasts(String key) async {
    final data = box.get(key);

    if (data == null) return null;

    return PopularContentModel.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<void> cachePodcasts(String key, PopularContentModel model) async {
    await box.put(key, model.toJson());
  }

  @override
  Future<List<EpisodeModel>?> getCachedEpisodes(String key) async {
    final data = box.get(key);
    if (data == null) return null;

    final List<dynamic> list = data;
    return list.map((e) => EpisodeModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<void> cacheEpisodes(String key, List<EpisodeModel> episodes) async {
    await box.put(key, episodes.map((e) => e.toJson()).toList());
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
