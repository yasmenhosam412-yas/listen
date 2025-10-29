import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';

class UserForgetPassUseCase {
  final UserRepository userRepository;

  UserForgetPassUseCase({required this.userRepository});

  Future<Either<Failure, String>> call(ForgetPassEntity forgetPassEntity) {
    return userRepository.userForgetPass(forgetPassEntity);
  }
}
