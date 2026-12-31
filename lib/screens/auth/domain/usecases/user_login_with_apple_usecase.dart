import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';

class UserLoginWithAppleUseCase {
  final UserRepository userRepository;

  UserLoginWithAppleUseCase({required this.userRepository});

  Future<Either<Failure, UserModel>> call({String type = ''}) {
    return userRepository.userLoginWithApple(type: type);
  }
}
