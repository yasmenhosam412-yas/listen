import 'package:shared_preferences/shared_preferences.dart';

class PodcastProgressStore {
  static const _keyPrefix = 'podcast_progress_';

  Future<void> saveProgress(String episodeId, Duration progress, {bool isCompleted = false}) async {
    if (episodeId.isEmpty) return;
    
    // Don't save 0 progress unless it's explicitly completed or we really mean to reset.
    if (progress.inSeconds <= 0 && !isCompleted) return;

    final prefs = await SharedPreferences.getInstance();
    // Using individual keys for better performance than one giant JSON map
    await prefs.setInt('$_keyPrefix$episodeId', progress.inSeconds);
  }

  Future<Duration?> getProgress(String episodeId) async {
    if (episodeId.isEmpty) return null;
    
    final prefs = await SharedPreferences.getInstance();
    final seconds = prefs.getInt('$_keyPrefix$episodeId');

    return seconds != null ? Duration(seconds: seconds) : null;
  }
  
  Future<void> clearProgress(String episodeId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_keyPrefix$episodeId');
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith(_keyPrefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}
