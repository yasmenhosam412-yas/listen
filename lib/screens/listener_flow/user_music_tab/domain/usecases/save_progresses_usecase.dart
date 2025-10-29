import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/repositiory/music_repo.dart';

class SaveProgressesUrlUseCase {
  final MusicRepository musicRepositroy;

  SaveProgressesUrlUseCase({required this.musicRepositroy});

  Future<Either<Failure, void>> call(UserProgressModel userProgress) {
    return musicRepositroy.saveUserProgresses(userProgress);
  }
}
