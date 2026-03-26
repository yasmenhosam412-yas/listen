import 'dart:math';

import 'package:bloc/bloc.dart';
import 'package:liste/screens/listener_flow/audio_books/domain/usecase/get_audio_books_usecase.dart';
import 'package:meta/meta.dart';

import '../../domain/entity/books_entity.dart';

part 'audiobook_event.dart';

part 'audiobook_state.dart';

class AudiobookBloc extends Bloc<AudiobookEvent, AudiobookState> {
  final GetAudioBooksUsecase getAudioBooksUsecase;

  AudiobookBloc(this.getAudioBooksUsecase) : super(AudiobookInitial()) {
    on<AudiobookEvent>((event, emit) async {
      emit(AudiobookLoading());
      final result = await getAudioBooksUsecase.call();
      result.fold(
        (l) {
          emit(AudiobookError(error: l.message));
        },
        (r) {
          emit(AudiobookLoaded(r));
        },
      );
    });
  }
}
