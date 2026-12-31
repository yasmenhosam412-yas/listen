import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';
import 'package:liste/screens/auth/domain/usecases/auto_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/forget_pass_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/get_user_type_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_with_apple_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_with_google_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_signup_usecase.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';

const _listener = UserModel(
  id: 'uid-1',
  username: 'Rawi',
  email: 'user@example.com',
  image: '',
  type: 'listener',
  listeningCategories: ['news'],
);

void main() {
  late _FakeUserRepository repository;
  late AuthBloc bloc;

  setUp(() {
    repository = _FakeUserRepository();
    bloc = AuthBloc(
      userSignupUseCase: UserSignupUseCase(userRepository: repository),
      userLoginUseCase: UserLoginUseCase(userRepository: repository),
      userLoginWithGoogleUseCase: UserLoginWithGoogleUseCase(
        userRepository: repository,
      ),
      userLoginWithAppleUseCase: UserLoginWithAppleUseCase(
        userRepository: repository,
      ),
      userForgetPassUseCase: UserForgetPassUseCase(userRepository: repository),
      autoLoginUseCase: AutoLoginUseCase(userRepository: repository),
      saveUserDatalocalUseCase: SaveUserDatalocalUseCase(
        userRepository: repository,
      ),
      getUserTypeUseCase: GetUserTypeUseCase(userRepository: repository),
    );
  });

  tearDown(() async {
    await bloc.close();
  });

  test('successful Apple authentication updates auth state', () async {
    repository.appleResult = const Right(_listener);

    final states = <AuthStateSnapshot>[];
    final sub = bloc.stream.listen((state) {
      states.add(
        AuthStateSnapshot(state.requestState, state.userModel.id, state.error),
      );
    });

    bloc.add(const LoginWithAppleEvent(type: 'listener'));
    await pumpEventQueue();

    expect(states.first.requestState, RequestState.loading);
    expect(states.last.requestState, RequestState.loaded);
    expect(states.last.userId, 'uid-1');
    expect(repository.savedUid, 'uid-1');
    await sub.cancel();
  });

  test('Apple cancellation does not emit an error state', () async {
    repository.appleResult = const Left(
      ServerFailure('apple_sign_in_canceled'),
    );

    bloc.add(const LoginWithAppleEvent(type: 'listener'));
    await pumpEventQueue();

    expect(bloc.state.requestState, RequestState.initial);
    expect(bloc.state.error, isEmpty);
  });

  test(
    'Apple Firebase failure updates auth state with the error code',
    () async {
      repository.appleResult = const Left(
        ServerFailure('account-exists-with-different-credential'),
      );

      bloc.add(const LoginWithAppleEvent(type: 'listener'));
      await pumpEventQueue();

      expect(bloc.state.requestState, RequestState.error);
      expect(bloc.state.error, 'account-exists-with-different-credential');
    },
  );

  test('existing Google Sign-In still updates auth state', () async {
    repository.googleResult = const Right(_listener);

    bloc.add(const LoginWithGoogleEvent(type: 'listener'));
    await pumpEventQueue();

    expect(bloc.state.requestState, RequestState.loaded);
    expect(bloc.state.userModel.id, 'uid-1');
    expect(repository.googleCalls, 1);
  });
}

class AuthStateSnapshot {
  final RequestState requestState;
  final String userId;
  final String error;

  AuthStateSnapshot(this.requestState, this.userId, this.error);
}

class _FakeUserRepository implements UserRepository {
  Either<Failure, UserModel> appleResult = const Right(_listener);
  Either<Failure, UserModel> googleResult = const Right(_listener);
  String? savedUid;
  int googleCalls = 0;

  @override
  Future<Either<Failure, UserModel>> userLoginWithApple({
    String type = '',
  }) async {
    return appleResult;
  }

  @override
  Future<Either<Failure, UserModel>> userLoginWithGoogle({
    String type = '',
  }) async {
    googleCalls += 1;
    return googleResult;
  }

  @override
  Future<Either<Failure, String>> saveUserData(
    LocalUserDataEntity localEntity,
  ) async {
    savedUid = localEntity.uid;
    return const Right('saved');
  }

  @override
  Future<Either<Failure, LocalUserDataEntity>> getUserData() {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, LocalUserDataEntity>> getUserType(String uid) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, String>> userForgetPass(
    ForgetPassEntity forgetPassData,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, UserModel>> userLogin(LoginEntity loginData) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, UserModel>> userSignup(SignupEntity signupData) {
    throw UnimplementedError();
  }
}
