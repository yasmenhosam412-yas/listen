part of 'stories_bloc.dart';

class StoriesState {
  const StoriesState({
    this.requestState = RequestState.initial,
    this.stories = const [],
    this.generatingStoryId,
    this.generatingChunk = 0,
    this.generatingTotal = 0,
    this.saving = false,
    this.error,
    this.successMessage,
  });

  final RequestState requestState;
  final List<StoryEntity> stories;
  final String? generatingStoryId;
  final int generatingChunk;
  final int generatingTotal;
  final bool saving;
  final String? error;
  final String? successMessage;

  bool get isGenerating => generatingStoryId != null;

  StoriesState copyWith({
    RequestState? requestState,
    List<StoryEntity>? stories,
    String? generatingStoryId,
    int? generatingChunk,
    int? generatingTotal,
    bool? saving,
    String? error,
    String? successMessage,
    bool clearGenerating = false,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return StoriesState(
      requestState: requestState ?? this.requestState,
      stories: stories ?? this.stories,
      generatingStoryId:
          clearGenerating ? null : generatingStoryId ?? this.generatingStoryId,
      generatingChunk:
          clearGenerating ? 0 : generatingChunk ?? this.generatingChunk,
      generatingTotal:
          clearGenerating ? 0 : generatingTotal ?? this.generatingTotal,
      saving: saving ?? this.saving,
      error: clearError ? null : error ?? this.error,
      successMessage:
          clearMessage ? null : successMessage ?? this.successMessage,
    );
  }
}
