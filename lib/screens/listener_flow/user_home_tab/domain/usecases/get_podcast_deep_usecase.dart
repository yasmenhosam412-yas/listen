import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class GetPodcastDeepUsecase {
  final HomeRepository homeRepository;

  GetPodcastDeepUsecase({required this.homeRepository});

  Future<Either<Failure, EpisodeModel?>> call(
    String uid,
    String type,
    String channelId,
  ) async {
    return homeRepository.getPodcastDeep(uid, type, channelId);
  }
}
