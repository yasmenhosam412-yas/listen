import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../../../core/errors/failure.dart';

class GetCompletedUseCase {
  final ProfileRepository profileRepository;

  GetCompletedUseCase({required this.profileRepository});

  Future<Either<Failure, List<UserProgressModel>>> call() async {
    return profileRepository.getUserCompleted();
  }
}
