import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

class ClearUserProgresses {
  final ProfileRepository profileRepository;

  ClearUserProgresses({required this.profileRepository});

  Future<Either<Failure, void>> clearProgresses() async{
    return await profileRepository.clearUserProgresses();
  }
}