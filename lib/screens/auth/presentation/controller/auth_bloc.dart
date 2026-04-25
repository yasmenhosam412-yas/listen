import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/usecases/auto_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/forget_pass_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/get_user_type_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_signup_usecase.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';


class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final UserSignupUseCase userSignupUseCase;
  final UserLoginUseCase userLoginUseCase;
  final UserForgetPassUseCase userForgetPassUseCase;
  final AutoLoginUseCase autoLoginUseCase;
  final SaveUserDatalocalUseCase saveUserDatalocalUseCase;
  final GetUserTypeUseCase getUserTypeUseCase;

  AuthBloc(
    this.userSignupUseCase,
    this.userLoginUseCase,
    this.userForgetPassUseCase,
    this.autoLoginUseCase,
    this.saveUserDatalocalUseCase,
    this.getUserTypeUseCase,
  ) : super(AuthState()) {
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
        ),
      );
      result.fold(
        (l) {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) {
          emit(AuthState(requestState: RequestState.loaded, userModel: r, userType: r.type));
        },
      );
    });
    on<LoginEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await userLoginUseCase.call(
        LoginEntity(email: event.email, password: event.pass),
      );
      result.fold(
        (l) {
          emit(AuthState(requestState: RequestState.error, error: l.message));
        },
        (r) {
          emit(AuthState(requestState: RequestState.loaded, userModel: r, userType: r.type));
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
          emit(AuthState(requestState: RequestState.loaded, userType: r.type, categories: r.categories));
        },
      );
    });

    on<FetchUserTypeEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await getUserTypeUseCase.call(event.uid);
      result.fold(
        (l) => emit(AuthState(requestState: RequestState.error, error: l.message)),
        (r) => emit(AuthState(requestState: RequestState.loaded, userType: r)),
      );
    });

    on<SaveUserForAutoLoginEvent>((event, emit) async {
      emit(AuthState(requestState: RequestState.loading));
      final result = await saveUserDatalocalUseCase.call(
        LocalUserDataEntity(uid: event.uid, type: event.type, categories: event.cats),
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
  }
}
