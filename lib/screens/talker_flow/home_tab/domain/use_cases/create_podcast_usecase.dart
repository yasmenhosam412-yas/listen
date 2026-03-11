import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';

import '../repositories/home_talker_repo.dart';

class CreatePodcastUsecase {
  final HomeTalkerRepo homeTalkerRepo;

  CreatePodcastUsecase({required this.homeTalkerRepo});

  Future<Either<Failure, void>> call(PodcastModel podcastModel) async {
    return await homeTalkerRepo.createPodcast(podcastModel);
  }
}
