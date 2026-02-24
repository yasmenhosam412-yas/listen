import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../../../../core/errors/failure.dart';
import '../repositiory/pofile_repository.dart';

class GetPodcastEpisodes {

  final ProfileRepository profileRepository;

  GetPodcastEpisodes({required this.profileRepository});

  Future<Either<Failure, List<EpisodeModel>>> call(String uuid) async {
    return profileRepository.getPodcastEpisodes(uuid);
  }

}