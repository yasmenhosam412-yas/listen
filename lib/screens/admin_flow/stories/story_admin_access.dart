import 'package:firebase_auth/firebase_auth.dart';

abstract final class StoryAdminAccess {
  static const emails = String.fromEnvironment('STORY_ADMIN_EMAILS');

  static bool allows(String? email) {
    final value = email?.trim().toLowerCase() ?? '';
    if (value.isEmpty) return false;
    final configured = emails
        .split(',')
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toList();
    if (configured.isEmpty) return true;
    return configured.contains(value);
  }

  static bool get currentUserAllowed =>
      allows(FirebaseAuth.instance.currentUser?.email);
}
