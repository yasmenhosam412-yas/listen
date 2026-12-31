import 'package:dartz/dartz.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';

import '../../../../core/errors/failure.dart';

abstract class UserRepository {
  Future<Either<Failure, UserModel>> userLogin(LoginEntity loginData);

  Future<Either<Failure, UserModel>> userLoginWithGoogle({String type = ''});

  Future<Either<Failure, UserModel>> userLoginWithApple({String type = ''});

  Future<Either<Failure, UserModel>> userSignup(SignupEntity signupData);

  Future<Either<Failure, String>> userForgetPass(
    ForgetPassEntity forgetPassData,
  );

  Future<Either<Failure, String>> saveUserData(LocalUserDataEntity localEntity);

  Future<Either<Failure, LocalUserDataEntity>> getUserData();

  Future<Either<Failure, LocalUserDataEntity>> getUserType(String uid);
}
