import 'package:just_audio/just_audio.dart';

class GlobalAudioPlayer {
  GlobalAudioPlayer._();

  static final GlobalAudioPlayer instance = GlobalAudioPlayer._();

  final AudioPlayer player = AudioPlayer();

  Stream<Duration> get positionStream => player.positionStream;

  Stream<PlayerState> get playerStateStream => player.playerStateStream;

  Stream<Duration?> get durationStream => player.durationStream;

  Future<void> setUrl(String url) async {
    await player.setUrl(url);
  }


  Future<void> setSpeed(double speed) async {
    await player.setSpeed(speed);
  }

  Future<void> play() async => player.play();

  Future<void> pause() async => player.pause();

  Future<void> stop() async => player.stop();

  Future<void> seek(Duration d) async => player.seek(d);

  Future<Duration?> getDuration() async => player.duration;

  Future<Duration> getPosition() async => player.position;

  double get currentSpeed => player.speed;

}
