import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class GetUserProfileCategoriesUseCase {
  final HomeRepository homeRepository;

  GetUserProfileCategoriesUseCase({required this.homeRepository});

  Future<Either<Failure, UserCategoriesEntity>> call(String uid) {
    return homeRepository.getUserProfile(uid);
  }
}
