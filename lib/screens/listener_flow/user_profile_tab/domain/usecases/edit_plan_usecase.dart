import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../../../core/errors/failure.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';

class EditPlanUseCase {
  final ProfileRepository profileRepository;

  EditPlanUseCase({required this.profileRepository});

  Future<Either<Failure, UserPlan>> call(String uid, UserPlan userPlan) async {
    return profileRepository.editUserPlan(uid, userPlan);
  }
}
