import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';

abstract class AuthLocalDataSource{
  Future<LocalUserDataEntity> getUserData();
  Future<void> saveUserData(LocalUserDataEntity userData);
}