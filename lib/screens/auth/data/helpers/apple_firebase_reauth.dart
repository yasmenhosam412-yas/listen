import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/screens/auth/data/datasource/remote/apple_sign_in_client.dart';
import 'package:liste/screens/auth/data/helpers/apple_sign_in_nonce.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

bool userHasAppleProvider(User user) {
  return user.providerData.any((info) => info.providerId == 'apple.com');
}

/// Reauthenticates an Apple user and returns the fresh authorization code.
Future<String> reauthenticateWithApple({
  required User user,
  required AppleSignInClient appleSignInClient,
}) async {
  final rawNonce = generateAppleSignInNonce();
  final hashedNonce = sha256OfAppleSignInNonce(rawNonce);

  final appleCredential = await appleSignInClient.getCredential(
    hashedNonce: hashedNonce,
  );

  final identityToken = requireAppleIdentityToken(
    appleCredential.identityToken,
  );

  final oauthCredential = AppleAuthProvider.credentialWithIDToken(
    identityToken,
    rawNonce,
    AppleFullPersonName(
      givenName: appleCredential.givenName,
      familyName: appleCredential.familyName,
    ),
  );

  await user.reauthenticateWithCredential(oauthCredential);
  return appleCredential.authorizationCode;
}

/// Reauthenticates Apple users and revokes the Apple token before deletion.
Future<void> revokeAppleTokenIfNeeded({
  required User user,
  required AppleSignInClient appleSignInClient,
}) async {
  if (!userHasAppleProvider(user)) return;

  final authorizationCode = await reauthenticateWithApple(
    user: user,
    appleSignInClient: appleSignInClient,
  );
  if (authorizationCode.isEmpty) return;

  try {
    await FirebaseAuth.instance.revokeTokenWithAuthorizationCode(
      authorizationCode,
    );
  } catch (_) {}
}

bool isAppleAuthorizationCanceled(Object error) {
  return error is SignInWithAppleAuthorizationException &&
      error.code == AuthorizationErrorCode.canceled;
}
