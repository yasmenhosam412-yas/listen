import '../../../../core/utils/enums.dart';

class SignupEntity {
  final String username;
  final String email;
  final String pass;
  final String confirmPass;
  final String userImage;
  final String type;
  final List<String> favouriteCategories;

  SignupEntity({
    required this.username,
    required this.email,
    required this.pass,
    required this.confirmPass,
    required this.type,
    required this.favouriteCategories,
    required this.userImage,
  });
}
