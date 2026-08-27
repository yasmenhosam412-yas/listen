import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../../../../core/errors/failure.dart';
import '../repositiory/home_repository.dart';

class SaveLastListenUseCase {
  final HomeRepository homeRepository;

  SaveLastListenUseCase({required this.homeRepository});

  Future<Either<Failure, void>> call(
    String uid,
    Duration progress,
    EpisodeModel episodeModel, {
    Duration? duration,
  }) {
    return homeRepository.saveLastListen(
      uid,
      episodeModel,
      progress,
      duration: duration,
    );
  }
}
