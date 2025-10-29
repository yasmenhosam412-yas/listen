import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';

class UserSignupUseCase {
  final UserRepository userRepository;

  UserSignupUseCase({required this.userRepository});

  Future<Either<Failure, UserModel>> call(SignupEntity signupEntity) {
    return userRepository.userSignup(signupEntity);
  }
}
