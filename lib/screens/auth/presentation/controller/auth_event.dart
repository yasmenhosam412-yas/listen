import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class SignupEvent extends AuthEvent {
  final String userName;
  final String email;
  final String pass;
  final String confirmPass;
  final String type;
  final String? image;
  final List<String> favouriteCategories;
  final String coachId;

  const SignupEvent({
    required this.userName,
    required this.email,
    required this.pass,
    required this.confirmPass,
    required this.type,
    this.image,
    required this.favouriteCategories,
    this.coachId = '',
  });
}

class LoginEvent extends AuthEvent {
  final String email;
  final String pass;
  final String selectedType;

  const LoginEvent({
    required this.email,
    required this.pass,
    required this.selectedType,
  });

  @override
  List<Object?> get props => [email, pass, selectedType];
}

class LoginWithGoogleEvent extends AuthEvent {
  final String type;

  const LoginWithGoogleEvent({required this.type});

  @override
  List<Object?> get props => [type];
}

class LoginWithAppleEvent extends AuthEvent {
  final String type;

  const LoginWithAppleEvent({required this.type});

  @override
  List<Object?> get props => [type];
}

class ForgetPassEvent extends AuthEvent {
  final String email;

  const ForgetPassEvent({required this.email});
}

class UserAutoLoginEvent extends AuthEvent {
  const UserAutoLoginEvent();
}

class FetchUserTypeEvent extends AuthEvent {
  final String uid;
  const FetchUserTypeEvent(this.uid);
}

class SaveUserForAutoLoginEvent extends AuthEvent {
  final String uid;
  final String type;
  final List<String> cats;

  const SaveUserForAutoLoginEvent(this.uid, this.type, this.cats);
}

class ResetAuthEvent extends AuthEvent {}
