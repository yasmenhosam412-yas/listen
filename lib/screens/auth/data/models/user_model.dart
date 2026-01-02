import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/auth/domain/entities/user_entity.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserModel {
  final String id;
  final String username;
  final String email;
  final String image;
  final String type;
  final List<String> listeningCategories;

  const UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.image,
    required this.type,
    required this.listeningCategories,
  });

  factory UserModel.fromFirebaseUser(User user) {
    return UserModel(
      id: user.uid,
      username: user.displayName ?? '',
      email: user.email ?? '',
      image: '',
      type: UserType.listener.name,
      listeningCategories: [],
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      image: json['image'] ?? '',
      type: json['type'] ?? '',
      listeningCategories:
          (json['categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  UserEntity toEntity() {
    return UserEntity(
      id: id,
      username: username,
      email: email,
      image: image,
      type: type,
      listeningCategories: listeningCategories,
    );
  }
}
