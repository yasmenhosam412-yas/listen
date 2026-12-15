import 'package:flutter_test/flutter_test.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/moderation/report_validator.dart';

void main() {
  const validator = UgcSafetyValidator();

  group('Report validation', () {
    test('authenticated user can submit a valid report', () {
      final result = validator.validateReport(
        reporterId: 'user_a',
        targetType: ModerationConstants.targetTypePodcast,
        targetId: 'user_b',
        targetUserId: 'user_b',
        reason: 'spam_or_misleading',
      );
      expect(result.isValid, isTrue);
    });

    test('unauthenticated user cannot submit a report', () {
      final result = validator.validateReport(
        reporterId: null,
        targetType: ModerationConstants.targetTypePodcast,
        targetId: 'user_b',
        targetUserId: 'user_b',
        reason: 'spam_or_misleading',
      );
      expect(result.error, ReportValidationError.unauthenticated);
    });

    test('user cannot report their own podcast', () {
      final result = validator.validateReport(
        reporterId: 'user_a',
        targetType: ModerationConstants.targetTypePodcast,
        targetId: 'user_a',
        targetUserId: 'user_a',
        reason: 'inappropriate_content',
      );
      expect(result.error, ReportValidationError.selfReport);
    });

    test('duplicate active reports are rejected', () {
      final result = validator.validateReport(
        reporterId: 'user_a',
        targetType: ModerationConstants.targetTypeUser,
        targetId: 'user_b',
        targetUserId: 'user_b',
        reason: 'harassment_or_bullying',
        hasActiveDuplicate: true,
      );
      expect(result.error, ReportValidationError.duplicateActive);
    });

    test('invalid report reasons are rejected', () {
      final result = validator.validateReport(
        reporterId: 'user_a',
        targetType: ModerationConstants.targetTypeUser,
        targetId: 'user_b',
        targetUserId: 'user_b',
        reason: 'not_a_real_reason',
      );
      expect(result.error, ReportValidationError.invalidReason);
    });

    test('forged podcast ownership (targetId != targetUserId) is rejected', () {
      final result = validator.validateReport(
        reporterId: 'user_a',
        targetType: ModerationConstants.targetTypePodcast,
        targetId: 'owner_real',
        targetUserId: 'forged_other_owner',
        reason: 'spam_or_misleading',
      );
      expect(result.error, ReportValidationError.invalidTarget);
    });
  });

  group('Block validation', () {
    test('user can block another user', () {
      final result = validator.validateBlock(
        currentUserId: 'user_a',
        blockedUserId: 'user_b',
      );
      expect(result.isValid, isTrue);
    });

    test('user cannot block themselves', () {
      final result = validator.validateBlock(
        currentUserId: 'user_a',
        blockedUserId: 'user_a',
      );
      expect(result.error, ReportValidationError.selfReport);
    });

    test('unauthenticated user cannot block', () {
      final result = validator.validateBlock(
        currentUserId: null,
        blockedUserId: 'user_b',
      );
      expect(result.error, ReportValidationError.unauthenticated);
    });
  });

  group('Discovery filtering', () {
    test('blocked users podcasts are excluded from discovery', () {
      final include = validator.shouldIncludeInDiscovery(
        moderationStatus: ModerationConstants.moderationPublished,
        publisherId: 'blocked_user',
        blockedRelationIds: {'blocked_user'},
      );
      expect(include, isFalse);
    });

    test('removed podcasts do not appear in public queries', () {
      final include = validator.shouldIncludeInDiscovery(
        moderationStatus: ModerationConstants.moderationRemoved,
        publisherId: 'creator',
        blockedRelationIds: {},
      );
      expect(include, isFalse);
    });

    test('published podcasts appear when not blocked', () {
      final include = validator.shouldIncludeInDiscovery(
        moderationStatus: null, // backward compatible for client filter
        publisherId: 'creator',
        blockedRelationIds: {},
      );
      expect(include, isTrue);
    });

    test(
      'client discovery still hides under_review even if query is published-only',
      () {
        final include = validator.shouldIncludeInDiscovery(
          moderationStatus: ModerationConstants.moderationUnderReview,
          publisherId: 'creator',
          blockedRelationIds: {},
        );
        expect(include, isFalse);
      },
    );
  });

  group('Moderation constants', () {
    test('report doc ids are deterministic for duplicate prevention', () {
      final id = ModerationConstants.reportDocId(
        reporterId: 'r1',
        targetType: 'podcast',
        targetId: 'p1',
      );
      expect(id, 'r1_podcast_p1');
    });
  });
}
