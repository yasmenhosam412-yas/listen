import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';

class PodcastAudioHandler extends BaseAudioHandler {
  final _player = AudioPlayer();
  final _progressStore = PodcastProgressStore();
  Timer? _progressTimer;

  PodcastAudioHandler() {
    _player.playbackEventStream.listen((event) {
      final playing = _player.playing;
      playbackState.add(playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState] ?? AudioProcessingState.idle,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: event.currentIndex,
      ));
    });

    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        skipToNext();
      }
    });

    // Start a periodic timer to save progress locally
    _progressTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _saveCurrentProgress();
    });
  }

  void _saveCurrentProgress() {
    final item = mediaItem.value;
    if (item != null && _player.playing) {
      final uuid = item.extras?['uuid'] ?? item.id;
      _progressStore.saveProgress(uuid, _player.position);
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() async {
    await _player.pause();
    _saveCurrentProgress();
  }

  @override
  Future<void> stop() async {
    _saveCurrentProgress();
    await _player.stop();
    _progressTimer?.cancel();
    return super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> skipToNext() async {
    final currentQueue = queue.value;
    final currentItem = mediaItem.value;
    if (currentQueue.isEmpty || currentItem == null) return;

    final index = currentQueue.indexWhere((item) => item.id == currentItem.id);
    if (index != -1 && index + 1 < currentQueue.length) {
      _saveCurrentProgress();
      await updateMediaItem(currentQueue[index + 1]);
      play();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    final currentQueue = queue.value;
    final currentItem = mediaItem.value;
    if (currentQueue.isEmpty || currentItem == null) return;

    final index = currentQueue.indexWhere((item) => item.id == currentItem.id);
    if (index > 0) {
      _saveCurrentProgress();
      await updateMediaItem(currentQueue[index - 1]);
      play();
    }
  }

  @override
  Future<void> updateQueue(List<MediaItem> newQueue) async {
    queue.add(newQueue);
  }

  @override
  Future<void> updateMediaItem(MediaItem item) async {
    // If it's already the same item, don't restart it to avoid interruption.
    if (mediaItem.value?.id == item.id && _player.audioSource != null) return;

    try {
      final uuid = item.extras?['uuid'] ?? item.id;
      final savedProgress = await _progressStore.getProgress(uuid);
      
      mediaItem.add(item);
      
      final initialPosition = item.extras?['progress'] != null 
          ? Duration(seconds: item.extras!['progress']) 
          : (savedProgress ?? Duration.zero);

      _player.setAudioSource(
        AudioSource.uri(
          Uri.parse(item.id),
          tag: item,
        ),
        initialPosition: initialPosition,
      ).then((duration) {
        if (duration != null) {
          mediaItem.add(item.copyWith(duration: duration));
        }
      }).catchError((e) {
        if (kDebugMode) {
          print("Error loading audio: $e");
        }
      });
    } catch (e) {
      if (kDebugMode) {
        print("Error updating media item: $e");
      }
    }
  }

  AudioPlayer get player => _player;
}
