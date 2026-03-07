import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PodcastProgressStore {
  static const _key = 'podcast_progress';

  Future<void> saveProgress(String episodeId, Duration progress, {bool isCompleted = false}) async {
    if (episodeId.isEmpty) return;
    
    // Don't save 0 progress unless it's explicitly completed or we really mean to reset.
    // This prevents overwriting progress during initialization/loading.
    if (progress.inSeconds <= 0 && !isCompleted) return;

    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_key);
    
    Map<String, dynamic> data = {};
    if (jsonString != null && jsonString.isNotEmpty) {
      try {
        data = jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        data = {};
      }
    }

    data[episodeId] = progress.inSeconds;
    await prefs.setString(_key, jsonEncode(data));
  }

  Future<Duration?> getProgress(String episodeId) async {
    if (episodeId.isEmpty) return null;
    
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_key);

    if (jsonString == null || jsonString.isEmpty) return null;

    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final seconds = data[episodeId];
      return seconds != null ? Duration(seconds: seconds) : null;
    } catch (e) {
      return null;
    }
  }
  
  Future<void> clearProgress(String episodeId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_key);
    if (jsonString == null || jsonString.isEmpty) return;
    
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      data.remove(episodeId);
      await prefs.setString(_key, jsonEncode(data));
    } catch (e) {
      // ignore
    }
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
