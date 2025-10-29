import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class PodcastCacheManager {
  static const String _cacheKey = 'podcast_progress_cache';
  static final PodcastCacheManager _instance = PodcastCacheManager._internal();

  factory PodcastCacheManager() => _instance;

  PodcastCacheManager._internal();

  final CacheManager _cacheManager = CacheManager(
    Config(
      _cacheKey,
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 100,
    ),
  );

  Future<void> saveProgress(String episodeId, Duration progress) async {
    Map<String, dynamic> data = await _readCache();

    data[episodeId] = progress.inSeconds;

    final encoded = json.encode(data);
    await _cacheManager.putFile(
      _cacheKey,
      Uint8List.fromList(encoded.codeUnits),
      fileExtension: 'json',
    );
  }

  Future<Duration?> getProgress(String episodeId) async {
    Map<String, dynamic> data = await _readCache();

    if (data.containsKey(episodeId)) {
      return Duration(seconds: data[episodeId]);
    }
    return null;
  }

  Future<Map<String, dynamic>> _readCache() async {
    final cachedFile = await _cacheManager.getFileFromCache(_cacheKey);

    if (cachedFile != null) {
      final content = await cachedFile.file.readAsString();
      if (content.isNotEmpty) {
        try {
          return json.decode(content) as Map<String, dynamic>;
        } catch (_) {
          return {};
        }
      }
    }
    return {};
  }
}
