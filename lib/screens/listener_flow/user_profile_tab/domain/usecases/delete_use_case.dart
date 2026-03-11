import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../../../core/errors/failure.dart';

class DeleteUseCase {
  final ProfileRepository  profileRepository;

  DeleteUseCase({required this.profileRepository});


  Future<Either<Failure, String>> call(String episodeUuid, String uid) async {
    return await profileRepository.deleteUserPlan(episodeUuid, uid);
  }

}