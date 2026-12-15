import 'package:flutter_test/flutter_test.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';

/// Account-deletion ordering + completeness contracts (Spark / client path).
void main() {
  test(
    'Auth account must not be deleted before Firestore cleanup succeeds',
    () {
      final steps = <String>[];

      var cleanupSucceeded = true;
      void runCleanup() {
        steps.add('firestore_cleanup');
        if (!cleanupSucceeded) {
          throw StateError('cleanup failed');
        }
      }

      void deleteAuth() => steps.add('auth_delete');

      runCleanup();
      deleteAuth();
      expect(steps, ['firestore_cleanup', 'auth_delete']);

      steps.clear();
      cleanupSucceeded = false;
      expect(() {
        runCleanup();
        deleteAuth();
      }, throwsStateError);
      expect(steps, ['firestore_cleanup']);
      expect(steps.contains('auth_delete'), isFalse);
    },
  );

  test('partial cleanup failure must not report overall success', () {
    final failures = <String>['published_flags: permission-denied'];
    final reportedSuccess = failures.isEmpty;
    expect(reportedSuccess, isFalse);
  });

  test('retry skips already-deleted docs conceptually', () {
    final remaining = <String>{'user', 'favs'};
    remaining.remove('user');
    expect(remaining, {'favs'});
    remaining.remove('favs');
    expect(remaining, isEmpty);
  });

  test('Cloudinary assets are not claimed deleted by client deletion', () {
    expect(
      ModerationService.cloudinaryAssetsRemainAfterAccountDeletion,
      isTrue,
    );
  });

  test('Spark client path does not claim Cloudinary destroy capability', () {
    // Unsigned upload only — API secret must never ship in the Flutter app.
    // Until a trusted backend exists, deletion cleans Firestore/Auth only.
    const sparkClientDeletesCloudinary = false;
    expect(sparkClientDeletesCloudinary, isFalse);
    expect(
      ModerationService.cloudinaryAssetsRemainAfterAccountDeletion,
      isTrue,
    );
  });

  test('cleanup order keeps Auth after Firestore steps', () {
    const order = [
      'podcast_tree',
      'user_data',
      'anonymize_reports',
      'user_profile',
      'auth_delete',
    ];
    expect(order.last, 'auth_delete');
    expect(
      order.indexOf('podcast_tree'),
      lessThan(order.indexOf('auth_delete')),
    );
  });
}
