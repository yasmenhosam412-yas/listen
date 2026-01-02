import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

class ChangeUserPasswordUseCase {
  final ProfileRepository profileRepository;

  ChangeUserPasswordUseCase({required this.profileRepository});

  Future<Either<Failure, void>> call(String old, newPass) async {
    return await profileRepository.editPassword(old, newPass);
  }
}
