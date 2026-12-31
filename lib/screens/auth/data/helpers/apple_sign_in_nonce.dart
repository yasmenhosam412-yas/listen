import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';

const _nonceCharset =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';

/// Cryptographically secure nonce for Sign in with Apple.
String generateAppleSignInNonce([int length = 32]) {
  final random = Random.secure();
  return List.generate(
    length,
    (_) => _nonceCharset[random.nextInt(_nonceCharset.length)],
  ).join();
}

/// SHA-256 hash of [input], hex-encoded, as required by Apple's nonce field.
String sha256OfAppleSignInNonce(String input) {
  return sha256.convert(utf8.encode(input)).toString();
}

String appleDisplayName({String? givenName, String? familyName}) {
  return [
    givenName?.trim() ?? '',
    familyName?.trim() ?? '',
  ].where((part) => part.isNotEmpty).join(' ');
}

String requireAppleIdentityToken(String? identityToken) {
  if (identityToken == null || identityToken.isEmpty) {
    throw FirebaseAuthException(
      code: 'apple_missing_identity_token',
      message: 'Missing Apple identity token.',
    );
  }
  return identityToken;
}
