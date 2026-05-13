import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SleepTimerState extends Equatable {
  const SleepTimerState({this.secondsRemaining});

  /// Null when no timer; otherwise seconds left until pause.
  final int? secondsRemaining;

  bool get isActive => secondsRemaining != null && secondsRemaining! > 0;

  @override
  List<Object?> get props => [secondsRemaining];
}

/// Counts down while the app is running; when it reaches zero, invokes
/// [onElapsed] once (typically pause [audioHandler]).
class SleepTimerCubit extends Cubit<SleepTimerState> {
  SleepTimerCubit() : super(const SleepTimerState());

  Timer? _tick;
  VoidCallback? _onElapsed;

  void start(Duration duration, {required VoidCallback onElapsed}) {
    cancel();
    final total = duration.inSeconds;
    if (total <= 0) return;
    _onElapsed = onElapsed;
    emit(SleepTimerState(secondsRemaining: total));
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = state.secondsRemaining;
      if (left == null) {
        _tick?.cancel();
        return;
      }
      if (left <= 1) {
        _tick?.cancel();
        _tick = null;
        final cb = _onElapsed;
        _onElapsed = null;
        emit(const SleepTimerState());
        cb?.call();
      } else {
        emit(SleepTimerState(secondsRemaining: left - 1));
      }
    });
  }

  void cancel() {
    _tick?.cancel();
    _tick = null;
    _onElapsed = null;
    emit(const SleepTimerState());
  }

  @override
  Future<void> close() {
    _tick?.cancel();
    return super.close();
  }
}
