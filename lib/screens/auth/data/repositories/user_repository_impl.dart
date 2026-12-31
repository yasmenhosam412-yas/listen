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
    } on FirebaseException catch (e) {
      return Left(ServerFailure(_firebaseFailureCode(e)));
    } catch (e) {
      return Left(ServerFailure(_extractFailureCode(e)));
    }
  }

  @override
  Future<Either<Failure, UserModel>> userLoginWithGoogle({
    String type = '',
  }) async {
    try {
      final user = await remoteDataSource.loginWithGoogle(type: type);
      return Right(user);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(_firebaseFailureCode(e)));
    } catch (e) {
      return Left(ServerFailure(_extractFailureCode(e)));
    }
  }

  @override
  Future<Either<Failure, UserModel>> userLoginWithApple({
    String type = '',
  }) async {
    try {
      final user = await remoteDataSource.loginWithApple(type: type);
      return Right(user);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(_firebaseFailureCode(e)));
    } catch (e) {
      return Left(ServerFailure(_extractFailureCode(e)));
    }
  }

  String _firebaseFailureCode(FirebaseException e) =>
      e.code.isNotEmpty ? e.code : e.toString();

  /// Pulls Firebase-style codes out of wrapped/platform exceptions when possible.
  String _extractFailureCode(Object e) {
    final raw = e.toString();
    final match = RegExp(
      r'\[(?:firebase_auth|cloud_firestore|google_sign_in|sign_in_with_apple)/([^\]]+)\]',
      caseSensitive: false,
    ).firstMatch(raw);
    if (match != null) return match.group(1)!;
    return raw;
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
  Future<Either<Failure, LocalUserDataEntity>> getUserType(String uid) async {
    try {
      final session = await remoteDataSource.getUserType(uid);
      return Right(session);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
