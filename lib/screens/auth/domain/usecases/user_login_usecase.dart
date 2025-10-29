import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';

class UserLoginUseCase {
  final UserRepository userRepository;

  UserLoginUseCase({required this.userRepository});

  Future<Either<Failure, UserModel>> call(LoginEntity loginEntity) {
    return userRepository.userLogin(loginEntity);
  }
}
