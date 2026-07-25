import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasource.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/entities/user_entity.dart';

import '../../../../../core/helpers/save_image_cloudinary.dart';

class AuthRemoteDataSourceImpl extends AuthRemoteDataSource {
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  AuthRemoteDataSourceImpl({required this.auth, required this.firestore});

  @override
  Future<void> forgetPassword(ForgetPassEntity forgetPassData) async {
    await auth.sendPasswordResetEmail(email: forgetPassData.email);
  }

  @override
  Future<UserModel> login(LoginEntity loginData) async {
    try {
      final result = await auth.signInWithEmailAndPassword(
        email: loginData.email,
        password: loginData.password,
      );

      if (result.user == null) throw Exception("Failed To Login");

      final uid = result.user!.uid;

      final userDoc = await firestore
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) throw Exception("User data not found");

      return UserModel(
        id: userDoc.data()?['id'] ?? '',
        username: userDoc.data()?['username'] ?? '',
        email: userDoc.data()?['email'] ?? '',
        image: userDoc.data()?['image'] ?? '',
        type: userDoc.data()?['type'] ?? '',
        listeningCategories: List<String>.from(
          userDoc.data()?['categories'] ?? [],
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print("Login error: $e");
      }
      throw Exception("Unexpected error occurred: $e");
    }
  }

  @override
  Future<UserModel> signup(SignupEntity signupData) async {
    UserCredential? credential;
    try {
      credential = await auth.createUserWithEmailAndPassword(
        email: signupData.email,
        password: signupData.pass,
      );

      final user = credential.user;
      if (user == null) {
        throw Exception("Failed to signup");
      }

      await user.updateDisplayName(signupData.username);

      if (signupData.favouriteCategories.length > 5) {
        throw Exception("Maximum 5 categories allowed");
      }

      // Profile photo must not block account creation — upload often fails on
      // older/slow Android devices (cache paths, timeouts, weak networks).
      String imageUrl = "";
      if (signupData.userImage != null && signupData.userImage!.isNotEmpty) {
        try {
          imageUrl =
              await CloudinaryService.uploadImage(signupData.userImage!);
        } catch (e) {
          if (kDebugMode) {
            print("Signup profile image upload failed (continuing): $e");
          }
        }
      }

      final userData = UserEntity(
        id: user.uid,
        username: signupData.username,
        email: signupData.email,
        image: imageUrl,
        type: signupData.type,
        listeningCategories: signupData.favouriteCategories,
      );

      final userModel = await saveUserData(userData);
      try {
        await auth.signOut();
      } catch (_) {
        // Account + Firestore are valid; sign-out failure should not undo signup.
      }
      return userModel;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print("Signup FirebaseAuthException: ${e.code} — ${e.message}");
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print("Signup error: $e");
      }
      final created = credential?.user;
      if (created != null) {
        try {
          await created.delete();
        } catch (_) {
          // Best-effort: avoid leaving orphan auth users when profile/Firestore fails.
        }
      }
      rethrow;
    }
  }

  @override
  Future<UserModel> saveUserData(UserEntity userEntity) async {
    final userMap = {
      "uid": userEntity.id,
      "email": userEntity.email,
      "username": userEntity.username,
      "type": userEntity.type,
      "image": userEntity.image,
      "categories": userEntity.listeningCategories,
    };

    await firestore.collection("users").doc(userEntity.id).set(userMap);

    return UserModel(
      id: userEntity.id,
      email: userEntity.email,
      username: userEntity.username,
      type: userEntity.type,
      image: userEntity.image,
      listeningCategories: userEntity.listeningCategories,
    );
  }

  @override
  Future<String> getUserType(String uid) async {
    final doc = await firestore.collection("users").doc(uid).get();
    return doc.data()?['type'] ?? '';
  }
}
