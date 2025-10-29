import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

class GetUserProgress {
  final ProfileRepository profileRepository;

  GetUserProgress({required this.profileRepository});

  Future<Either<Failure, List<UserProgressModel>>> call() async {
    return profileRepository.getUserProgresses();
  }
}
