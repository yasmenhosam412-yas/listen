import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liste/screens/auth/data/helpers/apple_sign_in_nonce.dart';

void main() {
  test(
    'generateAppleSignInNonce returns a secure nonce of the requested length',
    () {
      final nonce = generateAppleSignInNonce();
      expect(nonce, hasLength(32));
      expect(generateAppleSignInNonce(), isNot(nonce));
    },
  );

  test('sha256OfAppleSignInNonce hashes the raw nonce', () {
    expect(
      sha256OfAppleSignInNonce('raw-nonce'),
      '2c5d107938053a2275f022c153c9a71f65ee07754b8bca543ee97a0c3cc66990',
    );
  });

  test('requireAppleIdentityToken rejects a missing identity token', () {
    expect(
      () => requireAppleIdentityToken(null),
      throwsA(
        isA<FirebaseAuthException>().having(
          (e) => e.code,
          'code',
          'apple_missing_identity_token',
        ),
      ),
    );
    expect(
      () => requireAppleIdentityToken(''),
      throwsA(isA<FirebaseAuthException>()),
    );
    expect(requireAppleIdentityToken('token'), 'token');
  });

  test('appleDisplayName ignores missing Apple name parts', () {
    expect(appleDisplayName(), '');
    expect(appleDisplayName(givenName: 'Yasmen'), 'Yasmen');
    expect(
      appleDisplayName(givenName: 'Yasmen', familyName: 'Ali'),
      'Yasmen Ali',
    );
  });
}
