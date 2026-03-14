import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/repositories/home_talker_repo.dart';

class DeletePodcastUsecase {
  final HomeTalkerRepo homeTalkerRepo;

  DeletePodcastUsecase({required this.homeTalkerRepo});

  Future<Either<Failure, void>> call() async {
    return await homeTalkerRepo.deletePodcast();
  }
}
