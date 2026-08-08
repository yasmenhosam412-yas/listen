import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';

class UserLoginWithGoogleUseCase {
  final UserRepository userRepository;

  UserLoginWithGoogleUseCase({required this.userRepository});

  Future<Either<Failure, UserModel>> call({String type = ''}) {
    return userRepository.userLoginWithGoogle(type: type);
  }
}
