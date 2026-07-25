import 'package:dartz/dartz.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasourse.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';

import '../datasource/remote/auth_remote_datasource.dart';

class UserRepositoryImpl extends UserRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  UserRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, String>> userForgetPass(
    ForgetPassEntity forgetPassData,
  ) async {
    try {
      await remoteDataSource.forgetPassword(forgetPassData);
      return Right("");
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserModel>> userLogin(LoginEntity loginData) async {
    try {
      final user = await remoteDataSource.login(loginData);
      return Right(user);
    } catch (e) {
      return Left(ServerFailure("sssssssssss :${e.toString()}"));
    }
  }

  @override
  Future<Either<Failure, UserModel>> userSignup(SignupEntity signupData) async {
    try {
      final user = await remoteDataSource.signup(signupData);
      return Right(user);
    } on FirebaseException catch (e) {
      // Auth + Firestore codes (network-request-failed, unavailable, …).
      return Left(ServerFailure(e.code.isNotEmpty ? e.code : e.toString()));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, LocalUserDataEntity>> getUserData() async {
    try {
      final userData = await localDataSource.getUserData();
      return Right(userData);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> saveUserData(
    LocalUserDataEntity localEntity,
  ) async {
    try {
      await localDataSource.saveUserData(localEntity);
      return Right("User Data Saved");
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> getUserType(String uid) async {
    try {
      final type = await remoteDataSource.getUserType(uid);
      return Right(type);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
