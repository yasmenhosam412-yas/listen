import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/monetization/monetization_config.dart';

class PodcastAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  late final AudioPlayer _player;
  final AndroidLoudnessEnhancer? _loudness;
  final PodcastProgressStore _progressStore = PodcastProgressStore();
  Timer? _progressTimer;
  StreamSubscription<Duration>? _crossfadeSub;
  ConcatenatingAudioSource _playlist = ConcatenatingAudioSource(children: []);
  int _sourceEpoch = 0;
  Future<void> _queueOp = Future.value();
  bool _crossfadeEnabled = false;
  bool _fadingOut = false;
  String? _resumeId;
  Duration _resumeAt = Duration.zero;
  bool _resumeSeeking = false;
  final Map<String, Duration> _knownDurations = {};

  PodcastAudioHandler()
      : _loudness = (!kIsWeb && Platform.isAndroid)
            ? AndroidLoudnessEnhancer()
            : null {
    _player = AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [
          if (_loudness != null) _loudness,
        ],
      ),
    );
    _notifyAudioHandlerAboutPlaybackEvents();
    _listenToCurrentIndex();
    _listenToSequenceState();
    _listenToDuration();
    _startProgressTimer();
    _listenCrossfade();
  }

  Future<void> setSkipSilenceEnabled(bool enabled) async {
    try {
      await _player.setSkipSilenceEnabled(enabled);
    } catch (e) {
      debugPrint('skipSilence: $e');
    }
  }

  Future<void> setNormalizeVolume(bool enabled) async {
    final effect = _loudness;
    if (effect == null) return;
    try {
      await effect.setEnabled(enabled);
      if (enabled) {
        await effect.setTargetGain(MonetizationConfig.normalizeTargetGain);
      }
    } catch (e) {
      debugPrint('normalize: $e');
    }
  }

  void setCrossfadeEnabled(bool enabled) {
    _crossfadeEnabled = enabled;
    if (!enabled) {
      _player.setVolume(1);
      _fadingOut = false;
    }
  }

  void _listenCrossfade() {
    _crossfadeSub = _player.positionStream.listen((pos) async {
      if (!_crossfadeEnabled) return;
      final dur = _player.duration;
      if (dur == null || dur <= Duration.zero) return;
      final remain = dur - pos;
      final fade = Duration(seconds: MonetizationConfig.crossfadeSeconds);
      if (remain <= fade && remain > Duration.zero && _player.hasNext) {
        final t = remain.inMilliseconds / fade.inMilliseconds;
        await _player.setVolume(t.clamp(0.12, 1.0));
        _fadingOut = true;
      } else if (_fadingOut) {
        _fadingOut = false;
        await _player.setVolume(1);
      }
    });
  }

  void _notifyAudioHandlerAboutPlaybackEvents() {
    _player.playbackEventStream.listen(
      (PlaybackEvent event) {
        final playing = _player.playing;
        playbackState.add(
          playbackState.value.copyWith(
            controls: [
              MediaControl.skipToPrevious,
              if (playing) MediaControl.pause else MediaControl.play,
              MediaControl.stop,
              MediaControl.skipToNext,
            ],
            systemActions: const {
              MediaAction.seek,
              MediaAction.seekForward,
              MediaAction.seekBackward,
            },
            androidCompactActionIndices: const [0, 1, 3],
            processingState:
                const {
                  ProcessingState.idle: AudioProcessingState.idle,
                  ProcessingState.loading: AudioProcessingState.loading,
                  ProcessingState.buffering: AudioProcessingState.buffering,
                  ProcessingState.ready: AudioProcessingState.ready,
                  ProcessingState.completed: AudioProcessingState.completed,
                }[_player.processingState] ??
                AudioProcessingState.error,
            playing: playing,
            updatePosition: _player.position,
            bufferedPosition: _player.bufferedPosition,
            speed: _player.speed,
            queueIndex: event.currentIndex,
          ),
        );
        if (_player.processingState == ProcessingState.ready) {
          unawaited(_seekResumeIfNeeded());
        }
      },
      onError: (Object e, StackTrace st) {
        debugPrint('Playback stream error: $e');
      },
    );
  }

  void _listenToCurrentIndex() {
    _player.currentIndexStream.listen((index) {
      final playlist = queue.value;
      if (index != null && index < playlist.length) {
        mediaItem.add(_withKnownDuration(playlist[index], _player.duration));
      }
    });
  }

  void _listenToDuration() {
    _player.durationStream.listen((duration) {
      final index = _player.currentIndex;
      if (index != null && index < queue.value.length && _positive(duration)) {
        final newQueue = List<MediaItem>.from(queue.value);
        final oldItem = newQueue[index];
        final newItem = _withKnownDuration(oldItem, duration);
        if (newItem.duration != oldItem.duration) {
          newQueue[index] = newItem;
          queue.add(newQueue);
          mediaItem.add(newItem);
        }
      }
      unawaited(_seekResumeIfNeeded());
    });
  }

  void _listenToSequenceState() {
    _player.sequenceStateStream.listen((SequenceState? sequenceState) {
      final sequence = sequenceState?.effectiveSequence;
      if (sequence == null || sequence.isEmpty) return;
      final items = <MediaItem>[];
      for (final source in sequence) {
        final tag = source.tag;
        if (tag is MediaItem) {
          items.add(_withKnownDuration(tag, tag.duration));
        }
      }
      if (items.isEmpty) return;
      queue.add(items);
      final index = _player.currentIndex;
      if (index != null && index < items.length) {
        final next = items[index];
        final current = mediaItem.value;
        if (current == null ||
            current.id != next.id ||
            current.duration != next.duration) {
          mediaItem.add(next);
        }
      }
    });
  }

  void _startProgressTimer() {
    _progressTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_player.playing) {
        _saveCurrentProgress();
      }
    });
  }

  Future<void> _saveCurrentProgress() async {
    final item = mediaItem.value;
    if (item == null) return;
    final key = _itemKey(item);
    // Don't replace a restored position with the few seconds played
    // before the resume seek lands.
    if (_resumeId == key &&
        _resumeAt.inSeconds > 2 &&
        _player.position.inSeconds + 2 < _resumeAt.inSeconds) {
      return;
    }
    await _progressStore.saveProgress(key, _player.position);
  }

  @override
  Future<void> play() async {
    try {
      await _player.play();
    } catch (e) {
      debugPrint("Error playing: $e");
    }
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    _saveCurrentProgress();
  }

  Future<void> hide() async {
    await stop();
  }

  @override
  Future<void> stop() async {
    _saveCurrentProgress();
    await _player.stop();
    _progressTimer?.cancel();
    await _crossfadeSub?.cancel();
    return super.stop();
  }

  /// Stops playback and drops the in-memory queue so the next account starts clean.
  Future<void> clearPlaybackSession() async {
    try {
      _progressTimer?.cancel();
      await _player.stop();
      await _playlist.clear();
      queue.add(const []);
      mediaItem.add(null);
      await super.stop();
    } catch (e) {
      debugPrint('clearPlaybackSession: $e');
    }
  }

  @override
  Future<void> setSpeed(double speed) async {
    try {
      await _player.setSpeed(speed);
    } catch (e) {
      debugPrint("Error setting speed: $e");
    }
  }

  double get speed => _player.speed;

  @override
  Future<void> seek(Duration position) async {
    _resumeAt = Duration.zero;
    _resumeId = null;
    try {
      await _player.seek(position);
    } catch (e) {
      if (e.toString().contains('abort') ||
          e.toString().contains('Connection aborted')) {
        debugPrint("Seek interrupted (expected): $e");
      } else {
        debugPrint("Error seeking: $e");
      }
    }
  }

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    await _skipToQueueItemInternal(index, autoPlay: true);
  }

  Future<void> _skipToQueueItemInternal(
    int index, {
    bool autoPlay = true,
  }) async {
    if (index < 0 || index >= queue.value.length) return;

    _saveCurrentProgress();

    final item = queue.value[index];
    final uuid = item.extras?['uuid'] ?? item.id;
    final savedProgress = await _progressStore.getProgress(uuid);

    final extraRaw = item.extras?['progress'];
    final extraSeconds = extraRaw is int
        ? extraRaw
        : extraRaw is num
            ? extraRaw.round()
            : 0;
    final savedSeconds = savedProgress?.inSeconds ?? 0;
    final initialPosition = Duration(
      seconds: extraSeconds >= savedSeconds ? extraSeconds : savedSeconds,
    );
    _armResume(item, initialPosition);

    try {
      if (_player.currentIndex == index && _player.audioSource != null) {
        // Already on the right item, just seek if needed
        if ((_player.position - initialPosition).abs() >
            const Duration(seconds: 2)) {
          await _player.seek(initialPosition);
        }
      } else {
        await _player.seek(initialPosition, index: index);
      }

      if (autoPlay) {
        play();
      }
    } catch (e) {
      if (e.toString().contains('abort') ||
          e.toString().contains('Connection aborted')) {
        debugPrint("SkipToQueueItem interrupted (expected): $e");
      } else {
        debugPrint("Error seeking: $e");
      }
    }
  }

  /// Stops the engine without tearing down the audio_service session.
  Future<void> stopEngine() async {
    _sourceEpoch++;
    try {
      await _player.pause();
      await _player.stop();
    } catch (e) {
      debugPrint('stopEngine: $e');
    }
  }

  Future<void> _runQueueOp(Future<void> Function(int epoch) op) {
    final epoch = ++_sourceEpoch;
    final done = Completer<void>();
    _queueOp = _queueOp.catchError((_) {}).then((_) async {
      try {
        if (epoch == _sourceEpoch) {
          await op(epoch);
        }
      } catch (e) {
        debugPrint('Queue op: $e');
      } finally {
        if (!done.isCompleted) done.complete();
      }
    });
    return done.future;
  }

  /// Full playlist replace. Callers that will seek/play themselves should
  /// pass [play] false so two sources never overlap.
  Future<void> replaceQueue(
    List<MediaItem> items, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool play = false,
  }) {
    return _runQueueOp(
      (epoch) => _replaceQueueLocked(
        items,
        epoch,
        initialIndex: initialIndex,
        initialPosition: initialPosition,
        play: play,
      ),
    );
  }

  Future<void> _replaceQueueLocked(
    List<MediaItem> items,
    int epoch, {
    required int initialIndex,
    required Duration initialPosition,
    required bool play,
  }) async {
    final stamped = [
      for (final item in items) _withKnownDuration(item, item.duration),
    ];
    queue.add(stamped);
    try {
      await _player.stop();
      if (epoch != _sourceEpoch) return;
      if (items.isEmpty) {
        _playlist = ConcatenatingAudioSource(children: const []);
        return;
      }
      _playlist = ConcatenatingAudioSource(
        children: stamped.map(_sourceFor).toList(),
        useLazyPreparation: true,
      );
      final idx = initialIndex.clamp(0, stamped.length - 1);
      _armResume(stamped[idx], initialPosition);
      mediaItem.add(stamped[idx]);
      await _player.setAudioSource(
        _playlist,
        initialIndex: idx,
        initialPosition: initialPosition.inSeconds > 0
            ? initialPosition
            : (_resumeId == _itemKey(items[idx]) ? _resumeAt : Duration.zero),
        preload: true,
      );
      if (epoch != _sourceEpoch) return;
      await _seekResumeIfNeeded();
      if (play) {
        await _player.play();
      }
    } catch (e) {
      if (e.toString().contains('abort') ||
          e.toString().contains('Connection aborted')) {
        debugPrint('Audio source replace interrupted (expected): $e');
      } else {
        debugPrint('Error replacing audio source: $e');
      }
    }
  }

  @override
  Future<void> updateQueue(List<MediaItem> queue) {
    return _runQueueOp((epoch) => _updateQueueLocked(queue, epoch));
  }

  Future<void> _updateQueueLocked(List<MediaItem> queue, int epoch) async {
    final oldQueue = this.queue.value;
    if (listEquals(oldQueue, queue)) return;

    final oldIds = oldQueue.map((e) => e.id).toList();
    final newIds = queue.map((e) => e.id).toList();

      if (listEquals(oldIds, newIds)) {
      this.queue.add([
        for (final item in queue) _withKnownDuration(item, item.duration),
      ]);
      return;
    }

    final currentItem = mediaItem.value;
    final currentId = currentItem?.id;
    var currentPosition = _player.position;
    final wasPlaying = _player.playing;

    if (currentPosition.inMilliseconds < 1500 &&
        _resumeAt.inSeconds > 2 &&
        currentItem != null &&
        _itemKey(currentItem) == _resumeId) {
      currentPosition = _resumeAt;
    }

    if (currentPosition.inMilliseconds < 1500) {
      final extraRaw = currentItem?.extras?['progress'];
      final extraSeconds = extraRaw is int
          ? extraRaw
          : extraRaw is num
              ? extraRaw.round()
              : 0;
      if (extraSeconds > 0) {
        currentPosition = Duration(seconds: extraSeconds);
      } else {
        final uuid = currentItem?.extras?['uuid'] ?? currentId;
        if (uuid is String && uuid.isNotEmpty) {
          final saved = await _progressStore.getProgress(uuid);
          if (saved != null && saved.inSeconds > 0) {
            currentPosition = saved;
          }
        }
      }
    }

    if (newIds.length > oldIds.length &&
        listEquals(oldIds, newIds.sublist(0, oldIds.length))) {
      final itemsToAppend = queue.sublist(oldIds.length);
      final newSources = itemsToAppend.map(_sourceFor).toList();

      if (_player.audioSource == _playlist) {
        await _playlist.addAll(newSources);
        this.queue.add([
          for (final item in queue) _withKnownDuration(item, item.duration),
        ]);
        return;
      }
    }

    if (epoch != _sourceEpoch) return;

    int nextIndex = -1;
    if (currentId != null) {
      nextIndex = queue.indexWhere((item) => item.id == currentId);
    }

    await _replaceQueueLocked(
      queue,
      epoch,
      initialIndex: nextIndex != -1 ? nextIndex : 0,
      initialPosition: nextIndex != -1 ? currentPosition : Duration.zero,
      play: wasPlaying,
    );
  }

  bool _positive(Duration? duration) =>
      duration != null && duration.inMilliseconds > 0;

  MediaItem _withKnownDuration(MediaItem item, Duration? incoming) {
    final key = _itemKey(item);
    if (_positive(incoming)) {
      _knownDurations[key] = incoming!;
      return item.duration == incoming ? item : item.copyWith(duration: incoming);
    }
    final known = _knownDurations[key];
    if (_positive(known)) {
      return item.duration == known ? item : item.copyWith(duration: known);
    }
    if (_positive(item.duration)) {
      _knownDurations[key] = item.duration!;
      return item;
    }
    return item;
  }

  String _itemKey(MediaItem item) {
    final uuid = (item.extras?['uuid'] as String?)?.trim() ?? '';
    return uuid.isNotEmpty ? uuid : item.id;
  }

  /// Streaming sources often ignore the first seek until duration is known.
  void _armResume(MediaItem item, Duration position) {
    final id = _itemKey(item);
    if (position.inSeconds > 2) {
      _resumeId = id;
      _resumeAt = position;
      return;
    }
    if (_resumeId == id && _resumeAt.inSeconds > 2) return;
    _resumeAt = Duration.zero;
    _resumeId = null;
  }

  Future<void> _seekResumeIfNeeded() async {
    if (_resumeSeeking || _resumeAt.inSeconds <= 2 || _resumeId == null) return;
    final item = mediaItem.value;
    if (item != null && _itemKey(item) != _resumeId) return;
    final dur = _player.duration;
    if (dur == null || dur.inMilliseconds <= 0) return;
    final target = _resumeAt < dur ? _resumeAt : dur;
    if (target.inSeconds <= 2) {
      _resumeAt = Duration.zero;
      _resumeId = null;
      return;
    }
    if (_player.position.inSeconds >= target.inSeconds - 2) {
      _resumeAt = Duration.zero;
      _resumeId = null;
      return;
    }
    _resumeSeeking = true;
    try {
      await _player.seek(target);
      if (_player.position.inSeconds >= target.inSeconds - 2) {
        _resumeAt = Duration.zero;
        _resumeId = null;
      }
    } catch (e) {
      debugPrint('resume seek: $e');
    } finally {
      _resumeSeeking = false;
    }
  }

  AudioSource _sourceFor(MediaItem item) {
    final localPath = item.extras?['localPath'] as String?;
    if (localPath != null && localPath.isNotEmpty) {
      return AudioSource.file(localPath, tag: item);
    }
    final uri = Uri.tryParse(item.id);
    if (uri != null && uri.scheme == 'file') {
      return AudioSource.file(uri.toFilePath(), tag: item);
    }
    return AudioSource.uri(Uri.parse(item.id), tag: item);
  }

  @override
  Future<void> updateMediaItem(MediaItem mediaItem) async {
    await _updateMediaItemInternal(mediaItem, autoPlay: true);
  }

  Future<void> _updateMediaItemInternal(
    MediaItem item, {
    bool autoPlay = true,
  }) async {
    final index = queue.value.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      if (_player.currentIndex != index) {
        await _skipToQueueItemInternal(index, autoPlay: autoPlay);
      }
    } else {
      // Check if we can just append instead of prepending to avoid reload
      final newQueue = [...queue.value, item];
      await updateQueue(newQueue);
      await _skipToQueueItemInternal(newQueue.length - 1, autoPlay: autoPlay);
    }
  }

  Future<void> setMediaItemWithoutPlay(MediaItem item) async {
    await _updateMediaItemInternal(item, autoPlay: false);
  }

  @override
  Future<void> onTaskRemoved() {
    stop();
    return super.onTaskRemoved();
  }

  @override
  Future<void> skipToNext() async {
    if (_crossfadeEnabled) {
      await _player.setVolume(1);
      _fadingOut = false;
    }
    await _player.seekToNext();
  }

  AudioPlayer get player => _player;
}

/// Length to show in the player. Ignores the temporary zero reported before
/// the episode metadata or a saved length is available.
Duration visiblePlaybackDuration(MediaItem? item, Duration? playerDuration) {
  if (playerDuration != null && playerDuration.inMilliseconds > 0) {
    return playerDuration;
  }
  final stored = item?.duration;
  if (stored != null && stored.inMilliseconds > 0) return stored;
  return Duration.zero;
}
