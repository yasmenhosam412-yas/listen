import 'package:dartz/dartz.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';

import '../../../../core/errors/failure.dart';
import '../repository/user_repository.dart';

class SaveUserDatalocalUseCase{
  final UserRepository userRepository;

  SaveUserDatalocalUseCase({required this.userRepository});

  Future<Either<Failure, String>> call(LocalUserDataEntity userData) {
    return userRepository.saveUserData(userData);
  }

}