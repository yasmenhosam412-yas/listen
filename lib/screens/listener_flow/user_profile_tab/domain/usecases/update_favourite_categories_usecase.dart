import 'package:dartz/dartz.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';

import '../../../../../core/errors/failure.dart';
import '../repositiory/pofile_repository.dart';

class UpdateFavouriteCategoriesUseCase {
  final ProfileRepository profileRepository;

  UpdateFavouriteCategoriesUseCase({required this.profileRepository});

  Future<Either<Failure, UserModel>> call(
    String uid,
    List<String> categories,
  ) {
    return profileRepository.updateFavouriteCategories(uid, categories);
  }
}
