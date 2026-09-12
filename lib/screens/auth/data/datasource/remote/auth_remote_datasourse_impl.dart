import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasource.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/forget_pass_entity.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/entities/login_entity.dart';
import 'package:liste/screens/auth/domain/entities/signup_entity.dart';
import 'package:liste/screens/auth/domain/entities/user_entity.dart';

import '../../../../../core/helpers/save_image_cloudinary.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final GoogleSignIn googleSignIn;

  AuthRemoteDataSourceImpl({
    required this.auth,
    required this.firestore,
    required this.googleSignIn,
  });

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

      final user = result.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Failed to login',
        );
      }

      final uid = user.uid;
      final userDoc = await firestore.collection('users').doc(uid).get();

      if (!userDoc.exists) {
        await auth.signOut();
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'User data not found',
        );
      }

      final data = userDoc.data() ?? <String, dynamic>{};

      return UserModel(
        id: data['uid']?.toString() ?? uid,
        username: data['username']?.toString() ?? '',
        email: data['email']?.toString() ?? '',
        image: data['image']?.toString() ?? '',
        type: data['type']?.toString() ?? '',
        listeningCategories: (data['categories'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        coachId: (data['coachId'] ?? '').toString(),
      );
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print("Login FirebaseAuthException: ${e.code} — ${e.message}");
      }
      rethrow;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("Login FirebaseException: ${e.code} — ${e.message}");
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print("Login error: $e");
      }
      rethrow;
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

      String imageUrl = "";
      if (signupData.userImage != null && signupData.userImage!.isNotEmpty) {
        try {
          imageUrl = await CloudinaryService.uploadImage(signupData.userImage!);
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
        coachId: signupData.coachId,
      );

      final userModel = await saveUserData(userData);
      try {
        await auth.signOut();
      } catch (_) {}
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
        } catch (_) {}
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
      "coachId": userEntity.coachId,
    };

    await firestore.collection("users").doc(userEntity.id).set(userMap);

    return UserModel(
      id: userEntity.id,
      email: userEntity.email,
      username: userEntity.username,
      type: userEntity.type,
      image: userEntity.image,
      listeningCategories: userEntity.listeningCategories,
      coachId: userEntity.coachId,
    );
  }

  @override
  Future<LocalUserDataEntity> getUserType(String uid) async {
    final doc = await firestore.collection("users").doc(uid).get();
    final data = doc.data() ?? {};
    return LocalUserDataEntity(
      uid: uid,
      type: (data['type'] ?? '').toString(),
      categories: List<String>.from(data['categories'] ?? const []),
    );
  }

  @override
  Future<UserModel> loginWithGoogle({String type = ''}) async {
    try {
      return await _loginWithGoogleInternal(type: type);
    } on GoogleSignInException catch (e) {
      if (_isAccountReauthFailure(e)) {
        // Stale Credential Manager session — clear and retry once.
        if (kDebugMode) {
          print('Google reauth failed; signing out and retrying once…');
        }
        await _clearGoogleSession();
        try {
          return await _loginWithGoogleInternal(type: type);
        } on GoogleSignInException catch (retryError) {
          _throwMappedGoogleSignInException(retryError);
        }
      }
      _throwMappedGoogleSignInException(e);
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print(
          "Google login FirebaseAuthException: "
          "${e.code} — ${e.message}",
        );
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print("Google login error: $e");
      }
      rethrow;
    }
  }

  Future<UserModel> _loginWithGoogleInternal({required String type}) async {
    // Avoid Credential Manager reauth against a stale account relationship.
    await _clearGoogleSession();

    final GoogleSignInAccount googleUser = await googleSignIn.authenticate();

    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message:
            'Missing Google ID token. Check serverClientId configuration.',
      );
    }

    // google_sign_in 7.x only provides idToken from authenticate().
    final credential = GoogleAuthProvider.credential(idToken: idToken);

    final UserCredential result = await auth.signInWithCredential(credential);

    final user = result.user;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Failed to login with Google',
      );
    }

    final userDoc = await firestore.collection('users').doc(user.uid).get();

    // Existing user
    if (userDoc.exists) {
      final data = userDoc.data()!;
      var accountType = (data['type'] as String?) ?? '';

      // First Google login may have no role yet — persist the selected one.
      if (accountType.isEmpty && type.isNotEmpty) {
        await firestore.collection('users').doc(user.uid).update({
          'type': type,
        });
        accountType = type;
      }

      return UserModel(
        id: data['uid']?.toString() ?? user.uid,
        username: data['username']?.toString() ?? user.displayName ?? '',
        email: data['email']?.toString() ?? user.email ?? '',
        image: data['image']?.toString() ?? user.photoURL ?? '',
        type: accountType,
        listeningCategories: (data['categories'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        coachId: (data['coachId'] ?? '').toString(),
      );
    }

    // New Google user
    final userData = UserEntity(
      id: user.uid,
      username: user.displayName ?? '',
      email: user.email ?? '',
      image: user.photoURL ?? '',
      type: type,
      listeningCategories: [],
    );

    return await saveUserData(userData);
  }

  Future<void> _clearGoogleSession() async {
    try {
      await googleSignIn.signOut();
    } catch (_) {}
  }

  bool _isAccountReauthFailure(GoogleSignInException e) {
    final description = (e.description ?? '').toLowerCase();
    // Do not match status [16] alone — that is also used for "Cancelled by user".
    return description.contains('account reauth failed');
  }

  bool _isUserCanceled(GoogleSignInException e) {
    if (e.code != GoogleSignInExceptionCode.canceled &&
        e.code != GoogleSignInExceptionCode.interrupted) {
      return false;
    }
    // Credential Manager reports config/SHA failures as "canceled" too.
    return !_isAccountReauthFailure(e);
  }

  Never _throwMappedGoogleSignInException(GoogleSignInException e) {
    // Keep visible in release/appbundle logs (logcat) for SHA / OAuth misconfig.
    debugPrint(
      "Google login GoogleSignInException: ${e.code} — ${e.description}",
    );
    if (_isUserCanceled(e)) {
      throw FirebaseAuthException(
        code: 'sign_in_canceled',
        message: e.description,
      );
    }
    if (_isAccountReauthFailure(e) ||
        e.code == GoogleSignInExceptionCode.clientConfigurationError ||
        e.code == GoogleSignInExceptionCode.providerConfigurationError) {
      throw FirebaseAuthException(
        code: 'google_reauth_failed',
        message: e.description,
      );
    }
    throw e;
  }
}
