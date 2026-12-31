import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AppleSignInCredentialData {
  final String? identityToken;
  final String authorizationCode;
  final String? email;
  final String? givenName;
  final String? familyName;

  const AppleSignInCredentialData({
    required this.identityToken,
    required this.authorizationCode,
    this.email,
    this.givenName,
    this.familyName,
  });
}

abstract class AppleSignInClient {
  Future<AppleSignInCredentialData> getCredential({
    required String hashedNonce,
  });
}

class AppleSignInClientImpl implements AppleSignInClient {
  const AppleSignInClientImpl();

  @override
  Future<AppleSignInCredentialData> getCredential({
    required String hashedNonce,
  }) async {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );

    return AppleSignInCredentialData(
      identityToken: credential.identityToken,
      authorizationCode: credential.authorizationCode,
      email: credential.email,
      givenName: credential.givenName,
      familyName: credential.familyName,
    );
  }
}
