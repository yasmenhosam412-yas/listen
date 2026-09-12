
class UserEntity {
  final String id;
  final String username;
  final String email;
  final String image;
  final String type;
  final List<String> listeningCategories;
  final String coachId;

  UserEntity({
    required this.id,
    required this.username,
    required this.email,
    required this.image,
    required this.type,
    required this.listeningCategories,
    this.coachId = '',
  });
}
