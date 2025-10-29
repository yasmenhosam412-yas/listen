import 'package:dartz/dartz.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';
import '../../../../core/errors/failure.dart';

class AutoLoginUseCase {
  final UserRepository userRepository;

  AutoLoginUseCase({required this.userRepository});

  Future<Either<Failure, LocalUserDataEntity>> call() {
    return userRepository.getUserData();
  }
}
