import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasourse.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasource.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/data/repositories/user_repository_impl.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/entities/user_entity.dart';

const _appleUser = UserModel(
  id: 'apple-uid',
  username: 'Apple User',
  email: 'privaterelay@privaterelay.appleid.com',
  image: '',
  type: 'listener',
  listeningCategories: [],
);

const _googleUser = UserModel(
  id: 'google-uid',
  username: 'Google User',
  email: 'google@example.com',
  image: '',
  type: 'talker',
  listeningCategories: [],
);

void main() {
  late _FakeRemoteDataSource remote;
  late UserRepositoryImpl repository;

  setUp(() {
    remote = _FakeRemoteDataSource();
    repository = UserRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: _FakeLocalDataSource(),
    );
  });

  test('userLoginWithApple returns the authenticated user', () async {
    remote.appleUser = _appleUser;

    final result = await repository.userLoginWithApple(type: 'listener');

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('expected success'), (user) {
      expect(user.id, 'apple-uid');
      expect(user.email, 'privaterelay@privaterelay.appleid.com');
    });
    expect(remote.lastAppleType, 'listener');
  });

  test(
    'userLoginWithApple maps cancellation without treating it as success',
    () async {
      remote.appleError = FirebaseAuthException(
        code: 'apple_sign_in_canceled',
        message: 'canceled',
      );

      final result = await repository.userLoginWithApple(type: 'listener');

      expect(result.isLeft(), isTrue);
      result.fold(
        (failure) => expect(failure.message, 'apple_sign_in_canceled'),
        (_) => fail('expected cancellation failure'),
      );
    },
  );

  test('userLoginWithApple maps a missing identity token', () async {
    remote.appleError = FirebaseAuthException(
      code: 'apple_missing_identity_token',
    );

    final result = await repository.userLoginWithApple();

    result.fold(
      (failure) => expect(failure.message, 'apple_missing_identity_token'),
      (_) => fail('expected missing token failure'),
    );
  });

  test('userLoginWithApple maps Firebase authentication failures', () async {
    remote.appleError = FirebaseAuthException(
      code: 'account-exists-with-different-credential',
    );

    final result = await repository.userLoginWithApple();

    result.fold(
      (failure) =>
          expect(failure.message, 'account-exists-with-different-credential'),
      (_) => fail('expected collision failure'),
    );
  });

  test('userLoginWithGoogle still returns the Google user', () async {
    remote.googleUser = _googleUser;

    final result = await repository.userLoginWithGoogle(type: 'talker');

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('expected success'), (user) {
      expect(user.id, 'google-uid');
      expect(user.type, 'talker');
    });
    expect(remote.lastGoogleType, 'talker');
  });
}

class _FakeRemoteDataSource implements AuthRemoteDataSource {
  UserModel? appleUser;
  UserModel? googleUser;
  Object? appleError;
  String? lastAppleType;
  String? lastGoogleType;

  @override
  Future<UserModel> loginWithApple({String type = ''}) async {
    lastAppleType = type;
    final error = appleError;
    if (error != null) throw error;
    return appleUser!;
  }

  @override
  Future<UserModel> loginWithGoogle({String type = ''}) async {
    lastGoogleType = type;
    return googleUser!;
  }

  @override
  Future<void> forgetPassword(ForgetPassEntity forgetPassData) {
    throw UnimplementedError();
  }

  @override
  Future<LocalUserDataEntity> getUserType(String uid) {
    throw UnimplementedError();
  }

  @override
  Future<UserModel> login(LoginEntity loginData) {
    throw UnimplementedError();
  }

  @override
  Future<UserModel> saveUserData(UserEntity userEntity) {
    throw UnimplementedError();
  }

  @override
  Future<UserModel> signup(SignupEntity signupData) {
    throw UnimplementedError();
  }
}

class _FakeLocalDataSource implements AuthLocalDataSource {
  @override
  Future<LocalUserDataEntity> getUserData() {
    throw UnimplementedError();
  }

  @override
  Future<void> saveUserData(LocalUserDataEntity userData) async {}
}
