import 'package:dartz/dartz.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';

import '../../../../../core/errors/failure.dart';
import '../repositiory/pofile_repository.dart';

class EditUserProfileUseCase {
  final ProfileRepository profileRepository;

  EditUserProfileUseCase({required this.profileRepository});

  Future<Either<Failure, UserModel>> call(
    String uid,
    String username,
    String? image,
  ) async {
    return profileRepository.editUserProfile(username, uid, image);
  }
}
