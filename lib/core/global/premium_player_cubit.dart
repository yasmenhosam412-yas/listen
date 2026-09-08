import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PremiumPlayerState {
  const PremiumPlayerState({
    this.skipSilence = false,
    this.normalizeVolume = false,
    this.crossfade = false,
  });

  final bool skipSilence;
  final bool normalizeVolume;
  final bool crossfade;

  PremiumPlayerState copyWith({
    bool? skipSilence,
    bool? normalizeVolume,
    bool? crossfade,
  }) {
    return PremiumPlayerState(
      skipSilence: skipSilence ?? this.skipSilence,
      normalizeVolume: normalizeVolume ?? this.normalizeVolume,
      crossfade: crossfade ?? this.crossfade,
    );
  }
}

class PremiumPlayerCubit extends Cubit<PremiumPlayerState> {
  PremiumPlayerCubit() : super(const PremiumPlayerState()) {
    _load();
  }

  static const _skipKey = 'premium_skip_silence';
  static const _normKey = 'premium_normalize_volume';
  static const _fadeKey = 'premium_crossfade';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final next = PremiumPlayerState(
      skipSilence: prefs.getBool(_skipKey) ?? false,
      normalizeVolume: prefs.getBool(_normKey) ?? false,
      crossfade: prefs.getBool(_fadeKey) ?? false,
    );
    emit(next);
  }

  Future<void> setSkipSilence(bool value) async {
    final next = state.copyWith(skipSilence: value);
    emit(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_skipKey, value);
  }

  Future<void> setNormalizeVolume(bool value) async {
    final next = state.copyWith(normalizeVolume: value);
    emit(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_normKey, value);
  }

  Future<void> setCrossfade(bool value) async {
    final next = state.copyWith(crossfade: value);
    emit(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fadeKey, value);
  }

  Future<void> clearForFreeUser() async {
    if (!state.skipSilence && !state.normalizeVolume && !state.crossfade) {
      return;
    }
    await setSkipSilence(false);
    await setNormalizeVolume(false);
    await setCrossfade(false);
  }
}
