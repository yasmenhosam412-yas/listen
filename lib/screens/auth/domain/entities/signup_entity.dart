
class SignupEntity {
  final String username;
  final String email;
  final String pass;
  final String confirmPass;
  final String? userImage;
  final String type;
  final List<String> favouriteCategories;
  final String coachId;

  SignupEntity({
    required this.username,
    required this.email,
    required this.pass,
    required this.confirmPass,
    required this.type,
    required this.favouriteCategories,
    this.userImage,
    this.coachId = '',
  });
}
