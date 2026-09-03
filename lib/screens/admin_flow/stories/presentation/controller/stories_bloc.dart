import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:liste/screens/admin_flow/stories/domain/usecases/generate_story_audio_usecase.dart';
import 'package:liste/screens/admin_flow/stories/domain/usecases/get_stories_usecase.dart';
import 'package:liste/screens/admin_flow/stories/domain/usecases/save_story_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'stories_event.dart';
part 'stories_state.dart';

class StoriesBloc extends Bloc<StoriesEvent, StoriesState> {
  StoriesBloc({
    required this.getStoriesUsecase,
    required this.saveStoryUsecase,
    required this.generateStoryAudioUsecase,
  }) : super(const StoriesState()) {
    on<LoadStoriesEvent>(_onLoad);
    on<SaveStoryEvent>(_onSave);
    on<GenerateStoryAudioEvent>(_onGenerate);
  }

  final GetStoriesUsecase getStoriesUsecase;
  final SaveStoryUsecase saveStoryUsecase;
  final GenerateStoryAudioUsecase generateStoryAudioUsecase;

  Future<void> _onLoad(
    LoadStoriesEvent event,
    Emitter<StoriesState> emit,
  ) async {
    emit(
      state.copyWith(
        requestState: RequestState.loading,
        clearMessage: true,
        clearError: true,
      ),
    );
    final result = await getStoriesUsecase();
    if (emit.isDone) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          requestState: RequestState.error,
          error: failure.message,
        ),
      ),
      (stories) => emit(
        state.copyWith(
          requestState: RequestState.loaded,
          stories: stories,
        ),
      ),
    );
  }

  Future<void> _onSave(
    SaveStoryEvent event,
    Emitter<StoriesState> emit,
  ) async {
    emit(
      state.copyWith(
        saving: true,
        clearError: true,
        clearMessage: true,
      ),
    );
    final result = await saveStoryUsecase(event.story);
    if (emit.isDone) return;
    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            saving: false,
            error: failure.message,
          ),
        );
      },
      (_) async {
        emit(
          state.copyWith(
            saving: false,
            successMessage: AppTexts.storySaved,
          ),
        );
        add(const LoadStoriesEvent());
      },
    );
  }

  Future<void> _onGenerate(
    GenerateStoryAudioEvent event,
    Emitter<StoriesState> emit,
  ) async {
    emit(
      state.copyWith(
        generatingStoryId: event.story.id,
        generatingChunk: 0,
        generatingTotal: 0,
        clearError: true,
        clearMessage: true,
      ),
    );
    final result = await generateStoryAudioUsecase(
      event.story,
      onProgress: (current, total) {
        if (emit.isDone) return;
        emit(
          state.copyWith(
            generatingStoryId: event.story.id,
            generatingChunk: current,
            generatingTotal: total,
          ),
        );
      },
    );
    if (emit.isDone) return;
    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            clearGenerating: true,
            error: failure.message,
          ),
        );
      },
      (audioUrl) async {
        emit(
          state.copyWith(
            clearGenerating: true,
            successMessage: audioUrl.isEmpty
                ? AppTexts.storySaved
                : AppTexts.audioGeneratedSuccessfully,
          ),
        );
        add(const LoadStoriesEvent());
      },
    );
  }
}
