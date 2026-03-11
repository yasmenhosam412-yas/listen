import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../../../core/errors/failure.dart';

class GetUserPlanUseCase {
  final ProfileRepository profileRepository;

  GetUserPlanUseCase({required this.profileRepository});

  Future<Either<Failure, List<EpisodeModel>>> call(String uid) async {
    return profileRepository.getUserPlan(uid);
  }
}
