import 'package:dartz/dartz.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/repositories/home_talker_repo.dart';

import '../../../../../core/errors/failure.dart';
import '../../data/models/podcast_model.dart';

class GetPodcastUsecase {
  final HomeTalkerRepo homeTalkerRepo;

  GetPodcastUsecase({required this.homeTalkerRepo});

  Future<Either<Failure, PodcastModel?>> call() async {
    return await homeTalkerRepo.getPodcast();
  }
}
