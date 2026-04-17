import 'package:dartz/dartz.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';
import '../../../../core/errors/failure.dart';

class GetUserTypeUseCase {
  final UserRepository userRepository;

  GetUserTypeUseCase({required this.userRepository});

  Future<Either<Failure, String>> call(String uid) {
    return userRepository.getUserType(uid);
  }
}
