import 'package:liste/screens/auth/domain/entities/user_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';

import '../../models/user_model.dart';
import '../../../domain/entities/login_entity.dart';
import '../../../domain/entities/signup_entity.dart';
import '../../../domain/entities/forget_pass_entity.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> login(LoginEntity loginData);
  Future<UserModel> loginWithGoogle({String type = ''});
  Future<UserModel> loginWithApple({String type = ''});
  Future<UserModel> signup(SignupEntity signupData);
  Future<void> forgetPassword(ForgetPassEntity forgetPassData);
  Future<UserModel> saveUserData(UserEntity userEntity);
  Future<LocalUserDataEntity> getUserType(String uid);
}
