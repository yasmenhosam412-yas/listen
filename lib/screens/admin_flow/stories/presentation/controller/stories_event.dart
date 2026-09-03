part of 'stories_bloc.dart';

sealed class StoriesEvent {
  const StoriesEvent();
}

class LoadStoriesEvent extends StoriesEvent {
  const LoadStoriesEvent();
}

class SaveStoryEvent extends StoriesEvent {
  const SaveStoryEvent(this.story);

  final StoryEntity story;
}

class GenerateStoryAudioEvent extends StoriesEvent {
  const GenerateStoryAudioEvent(this.story);

  final StoryEntity story;
}
