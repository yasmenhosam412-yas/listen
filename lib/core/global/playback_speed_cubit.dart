import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlaybackSpeedState extends Equatable {
  const PlaybackSpeedState({this.speed = 1.0});

  final double speed;

  @override
  List<Object?> get props => [speed];
}

class PlaybackSpeedCubit extends Cubit<PlaybackSpeedState> {
  PlaybackSpeedCubit() : super(const PlaybackSpeedState()) {
    _loadSpeed();
  }

  static const String _speedKey = 'playback_speed';
  static const List<double> presets = [1.0, 1.25, 1.5, 2.0];

  Future<void> _loadSpeed() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_speedKey);
    if (saved != null && presets.contains(saved)) {
      emit(PlaybackSpeedState(speed: saved));
    }
  }

  Future<void> setSpeed(double speed) async {
    if (!presets.contains(speed)) return;
    emit(PlaybackSpeedState(speed: speed));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_speedKey, speed);
  }
}
