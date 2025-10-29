import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

class GetUserProfileUseCase{
  final ProfileRepository profileRepositort;

  GetUserProfileUseCase({required this.profileRepositort});

  Future<Either<Failure,UserModel>> call(String uid)async{
    return profileRepositort.getAllUserProfile(uid);
  }
}