import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/enums.dart';

class PodcastAudioHandler extends BaseAudioHandler {
  final AudioPlayer _player = AudioPlayer();
  final PodcastProgressStore _progressStore = PodcastProgressStore();
  final Dio _dio = Dio();

  Timer? _progressTimer;
  Timer? _stateTimer;

  final Map<String, Map<String, dynamic>> _cache = {};
  final Map<String, Future<Map<String, dynamic>?>> _resolving = {};

  PodcastAudioHandler() {
    _initListeners();
    _startProgressSaver();
  }

  // =========================
  // LISTENERS
  // =========================

  void _initListeners() {
    _player.playbackEventStream.listen((_) => _scheduleStateUpdate());

    _player.playerStateStream.listen((state) {
      _scheduleStateUpdate();

      if (state.processingState == ProcessingState.completed) {
        skipToNext();
      }
    });

    _player.positionStream.listen((pos) {
      playbackState.add(playbackState.value.copyWith(updatePosition: pos));
    });

    _player.bufferedPositionStream.listen((buffered) {
      playbackState.add(
        playbackState.value.copyWith(bufferedPosition: buffered),
      );
    });

    // 🔥 Listen to duration stream to update MediaItem automatically when metadata is loaded
    _player.durationStream.listen((dur) {
      final item = mediaItem.value;
      if (item != null && dur != null && dur != item.duration) {
        mediaItem.add(item.copyWith(duration: dur));
      }
    });
  }

  void _scheduleStateUpdate() {
    _stateTimer?.cancel();
    _stateTimer = Timer(const Duration(milliseconds: 200), _updateState);
  }

  void _updateState() {
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          _player.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        processingState: _mapState(_player.processingState),
        playing: _player.playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );
  }

  AudioProcessingState _mapState(ProcessingState s) {
    switch (s) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  // =========================
  // PROGRESS
  // =========================

  void _startProgressSaver() {
    _progressTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _saveProgress(),
    );
  }

  void _saveProgress() {
    final item = mediaItem.value;
    if (item != null) {
      final id = item.extras?['uuid'] ?? item.id;
      _progressStore.saveProgress(id, _player.position);
    }
  }

  Future<Map<String, dynamic>?> _resolve(String url) async {
    if (_cache.containsKey(url)) return _cache[url];
    if (_resolving.containsKey(url)) return _resolving[url];

    final future = () async {
      try {
        final res = await _dio
            .post("http://207.154.231.40:3001/audio", data: {"url": url})
            .timeout(const Duration(seconds: 15));

        final data = res.data;

        if (data == null || data["audioUrl"] == null) return null;

        final result = {
          "audioUrl": data["audioUrl"],
          "duration": data["duration"] ?? 0,
          "title": data["title"] ?? "Unknown",
        };

        _cache[url] = result;
        return result;
      } catch (e) {
        if (kDebugMode) print("Resolve error for $url: $e");
        return null;
      } finally {
        _resolving.remove(url);
      }
    }();

    _resolving[url] = future;
    return future;
  }

  Future<Map<String, dynamic>?> _resolveRetry(String url) async {
    for (int i = 0; i < 2; i++) {
      final r = await _resolve(url);
      if (r != null) return r;
      if (i == 0) await Future.delayed(const Duration(milliseconds: 500));
    }
    return null;
  }

  /// Prefetches YouTube or media metadata to speed up playback.
  void prefetch(List<String> urls) {
    for (final url in urls) {
      if (url.contains("youtube.com") || url.contains("youtu.be")) {
        _resolve(url);
      }
    }
  }

  // =========================
  // PLAYBACK CONTROL
  // =========================

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() async {
    await _player.pause();
    _saveProgress();
  }

  @override
  Future<void> stop() async {
    _saveProgress();
    await _player.stop();
    _progressTimer?.cancel();
    _stateTimer?.cancel();
    return super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  // =========================
  // QUEUE
  // =========================

  @override
  Future<void> skipToNext() async {
    final q = queue.value;
    final current = mediaItem.value;

    if (q.isEmpty || current == null) return;

    final index = q.indexWhere((e) => e.id == current.id);

    if (index + 1 < q.length) {
      await updateMediaItem(q[index + 1]);
      play();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    final q = queue.value;
    final current = mediaItem.value;

    if (q.isEmpty || current == null) return;

    final index = q.indexWhere((e) => e.id == current.id);

    if (index > 0) {
      await updateMediaItem(q[index - 1]);
      play();
    }
  }

  @override
  Future<void> updateQueue(List<MediaItem> newQueue) async {
    queue.add(newQueue);
  }

  // =========================
  // MAIN PLAYER
  // =========================

  @override
  Future<void> updateMediaItem(MediaItem item) async {
    try {
      final uuid = item.extras?['uuid'] ?? item.id;
      final saved = await _progressStore.getProgress(uuid);
      Duration start = saved ?? Duration.zero;

      final isYoutube =
          item.id.contains("youtube.com") ||
          item.id.contains("youtu.be") ||
          item.extras?['contentType'] == ContentType.youtube.name;

      String finalUrl = item.id;
      Duration? finalDuration = item.duration;

      // 🔥 Step 1: Update MediaItem immediately to show selection in UI instantly
      mediaItem.add(item);

      if (isYoutube) {
        // Step 2: Resolve YouTube URL if not cached
        if (!_cache.containsKey(item.id)) {
          playbackState.add(
            playbackState.value.copyWith(
              processingState: AudioProcessingState.loading,
            ),
          );
        }

        final res = await _resolveRetry(item.id);

        if (res == null) {
          playbackState.add(
            playbackState.value.copyWith(
              processingState: AudioProcessingState.error,
            ),
          );
          return;
        }

        finalUrl = res["audioUrl"];
        finalDuration = Duration(seconds: res["duration"] ?? 0);

        // Step 3: Update MediaItem with resolved duration
        mediaItem.add(item.copyWith(duration: finalDuration));
      }

      // Step 4: Set Audio Source and Start Playback flag
      await _player.setAudioSource(
        AudioSource.uri(
          Uri.parse(finalUrl),
          tag: item,
          headers: isYoutube
              ? {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36',
                }
              : null,
        ),
        initialPosition: start,
      );

      // Step 5: Final duration sync
      if (_player.duration != null &&
          _player.duration != mediaItem.value?.duration) {
        mediaItem.add(item.copyWith(duration: _player.duration));
      }

      _updateState();
    } catch (e) {
      if (kDebugMode) print("updateMediaItem error for ${item.id}: $e");
      playbackState.add(
        playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
        ),
      );
    }
  }

  AudioPlayer get player => _player;
}
