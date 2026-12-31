import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/usecases/auto_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/forget_pass_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/get_user_type_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_with_apple_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_with_google_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_signup_usecase.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final UserSignupUseCase userSignupUseCase;
  final UserLoginUseCase userLoginUseCase;
  final UserLoginWithGoogleUseCase userLoginWithGoogleUseCase;
  final UserLoginWithAppleUseCase userLoginWithAppleUseCase;
  final UserForgetPassUseCase userForgetPassUseCase;
  final AutoLoginUseCase autoLoginUseCase;
  final SaveUserDatalocalUseCase saveUserDatalocalUseCase;
  final GetUserTypeUseCase getUserTypeUseCase;

  AuthBloc({
    required this.userSignupUseCase,
    required this.userLoginUseCase,
    required this.userLoginWithGoogleUseCase,
    required this.userLoginWithAppleUseCase,
    required this.userForgetPassUseCase,
    required this.autoLoginUseCase,
    required this.saveUserDatalocalUseCase,
    required this.getUserTypeUseCase,
  }) : super(AuthState()) {
    on<ResetAuthEvent>((event, emit) => emit(AuthState()));

    on<SignupEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await userSignupUseCase.call(
        SignupEntity(
          username: event.userName,
          email: event.email,
          pass: event.pass,
          confirmPass: event.confirmPass,
          type: event.type,
          favouriteCategories: event.favouriteCategories,
          userImage: event.image,
          coachId: event.coachId,
        ),
      );
      result.fold(
        (l) {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) {
          emit(
            AuthState(
              requestState: RequestState.loaded,
              userModel: r,
              userType: r.type,
            ),
          );
        },
      );
    });

    on<LoginEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await userLoginUseCase.call(
        LoginEntity(email: event.email, password: event.pass),
      );
      await result.fold(
        (l) async {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) async {
          await _emitLoginSuccess(
            emit,
            user: r,
            selectedType: event.selectedType,
          );
        },
      );
    });

    on<LoginWithGoogleEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await userLoginWithGoogleUseCase.call(type: event.type);
      await result.fold(
        (l) async {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) async {
          await _emitLoginSuccess(emit, user: r, selectedType: event.type);
        },
      );
    });

    on<LoginWithAppleEvent>((event, emit) async {
      if (state.requestState == RequestState.loading) return;
      emit(AuthState(requestState: RequestState.loading));
      final result = await userLoginWithAppleUseCase.call(type: event.type);
      await result.fold(
        (l) async {
          if (_isAppleSignInCanceled(l.message)) {
            emit(AuthState());
            return;
          }
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) async {
          await _emitLoginSuccess(emit, user: r, selectedType: event.type);
        },
      );
    });

    on<ForgetPassEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await userForgetPassUseCase.call(
        ForgetPassEntity(email: event.email),
      );
      result.fold(
        (l) {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) {
          emit(AuthState(requestState: RequestState.loaded));
        },
      );
    });

    on<UserAutoLoginEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await autoLoginUseCase.call();
      result.fold(
        (l) {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) {
          emit(
            AuthState(
              requestState: RequestState.loaded,
              userType: _normalizedAuthType(r.type),
              categories: r.categories,
            ),
          );
        },
      );
    });

    on<FetchUserTypeEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await getUserTypeUseCase.call(event.uid);
      result.fold(
        (l) =>
            emit(AuthState(requestState: RequestState.error, error: l.message)),
        (session) => emit(
          AuthState(
            requestState: RequestState.loaded,
            userType: _normalizedAuthType(session.type),
            categories: session.categories,
          ),
        ),
      );
    });

    on<SaveUserForAutoLoginEvent>((event, emit) async {
      await saveUserDatalocalUseCase.call(
        LocalUserDataEntity(
          uid: event.uid,
          type: event.type,
          categories: event.cats,
        ),
      );
    });
  }

  Future<void> _emitLoginSuccess(
    Emitter<AuthState> emit, {
    required UserModel user,
    required String selectedType,
  }) async {
    final accountType = _normalizedAuthType(user.type);
    final chosenType = _normalizedAuthType(selectedType);

    if (accountType.isNotEmpty && accountType != chosenType) {
      try {
        await AppSessionReset.signOutAuthProviders();
      } catch (_) {}
      emit(
        AuthState(
          requestState: RequestState.error,
          error: accountType == 'listener'
              ? 'role_mismatch_listener'
              : 'role_mismatch_talker',
        ),
      );
      return;
    }

    final type = accountType.isNotEmpty ? accountType : chosenType;
    final resolvedUser = UserModel(
      id: user.id,
      username: user.username,
      email: user.email,
      image: user.image,
      type: type,
      listeningCategories: user.listeningCategories,
      coachId: user.coachId,
    );

    await saveUserDatalocalUseCase.call(
      LocalUserDataEntity(
        uid: resolvedUser.id,
        type: type,
        categories: resolvedUser.listeningCategories,
      ),
    );

    emit(
      AuthState(
        requestState: RequestState.loaded,
        userModel: resolvedUser,
        userType: type,
        categories: resolvedUser.listeningCategories,
      ),
    );
  }

  /// Auth only supports listener and talker. Legacy writer accounts map to talker.
  static String _normalizedAuthType(String type) =>
      type == 'writer' ? 'talker' : type;

  static bool _isAppleSignInCanceled(String error) {
    final normalized = error.toLowerCase();
    return normalized.contains('apple_sign_in_canceled') ||
        normalized.contains('authorizationerrorcode.canceled');
  }
}
