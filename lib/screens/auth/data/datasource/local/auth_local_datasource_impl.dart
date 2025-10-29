import 'dart:convert'; // Needed for jsonEncode / jsonDecode
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasourse.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';

class AuthLocalDataSourceImpl extends AuthLocalDataSource {
  final FlutterSecureStorage flutterSecureStorage;

  AuthLocalDataSourceImpl({required this.flutterSecureStorage});

  @override
  Future<LocalUserDataEntity> getUserData() async {
    final uid = await flutterSecureStorage.read(key: "uid") ?? "";
    final type = await flutterSecureStorage.read(key: "type") ?? "";
    final catsString = await flutterSecureStorage.read(key: "cats") ?? "[]";

    final cats = List<String>.from(jsonDecode(catsString));

    return LocalUserDataEntity(uid: uid, type: type, categories: cats);
  }

  @override
  Future<void> saveUserData(LocalUserDataEntity userData) async {
    await flutterSecureStorage.write(key: "uid", value: userData.uid);
    await flutterSecureStorage.write(key: "type", value: userData.type);

    final catsString = jsonEncode(userData.categories);
    await flutterSecureStorage.write(key: "cats", value: catsString);
  }
}
