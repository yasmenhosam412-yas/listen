import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';

class AuthState extends Equatable {
  final UserModel userModel;
  final RequestState requestState;
  final String error;
  final String userType;
  final List<String> categories;

  const AuthState({
    this.userModel = const UserModel(
      id: "0",
      username: "username",
      email: "",
      image: "image",
      type: "",
      listeningCategories: [],
    ),

    this.requestState = RequestState.initial,
    this.error = "",
    this.userType = '',
    this.categories = const [],
  });

  AuthState copyWith({
    UserModel? userModel,
    RequestState? requestState,
    String? error,
    String? userType,
    List<String>? categories
  }) {
    return AuthState(
      userModel: userModel ?? this.userModel,
      requestState: requestState ?? this.requestState,
      error: error ?? this.error,
      userType: userType ?? this.userType,
      categories: categories ?? this.categories
    );
  }

  @override
  List<Object?> get props => [userModel, requestState, error, userType];
}
