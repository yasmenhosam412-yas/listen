import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PodcastProgressStore {
  static const _key = 'podcast_progress';

  Future<void> saveProgress(String episodeId, Duration progress) async {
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
}
