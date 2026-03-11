import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../../../core/errors/failure.dart';

class SaveUserPlanUseCase{
  final ProfileRepository profileRepository;

  SaveUserPlanUseCase({required this.profileRepository});

  Future<Either<Failure, String>> call(String uid,EpisodeModel userPlan)async{
    return profileRepository.saveUserPlan(uid,userPlan);
  }
}