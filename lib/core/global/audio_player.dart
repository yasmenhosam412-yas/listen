import 'package:just_audio/just_audio.dart';

class GlobalAudioPlayer {
  GlobalAudioPlayer._privateConstructor();

  static final GlobalAudioPlayer instance =
      GlobalAudioPlayer._privateConstructor();

  final AudioPlayer _audioPlayer = AudioPlayer();

  AudioPlayer get player => _audioPlayer;

  Future<void> setUrl(String url) async {
    try {
      if (_audioPlayer.playing) {
        await _audioPlayer.stop();
      }

      try {
        await _audioPlayer.setUrl(url);
      } on PlayerException catch (e) {
        if (e.message?.contains('already initialized') ?? false) {
          print('AudioPlayer already initialized, resetting...');
          await _audioPlayer.stop();
          await _audioPlayer.setUrl(url);
        } else {
          rethrow;
        }
      }
    } on PlayerException catch (e) {
      print('PlayerException: ${e.message}');
    } on PlayerInterruptedException catch (e) {
      print('PlayerInterruptedException: ${e.message}');
    } catch (e) {
      print('Error setting URL: $e');
    }
  }

  Future<void> play() async {
    try {
      await _audioPlayer.play();
    } catch (e) {
      print('Error playing audio: $e');
    }
  }

  Future<void> pause() async {
    try {
      await _audioPlayer.pause();
    } catch (e) {
      print('Error pausing audio: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      print('Error stopping audio: $e');
    }
  }

  Future<void> seek(Duration position) async {
    try {
      await _audioPlayer.seek(position);
    } catch (e) {
      print('Error seeking audio: $e');
    }
  }

  Stream<Duration> get positionStream => _audioPlayer.positionStream;

  Stream<Duration?> get durationStream => _audioPlayer.durationStream;

  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;

  Future<Duration> getPosition() async => _audioPlayer.position;

  Future<Duration?> getDuration() async => _audioPlayer.duration;

  void dispose() {
    _audioPlayer.dispose();
  }
}
