import 'package:flutter_test/flutter_test.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/moderation/podcast_discovery_queries.dart';

void main() {
  group('PodcastDiscoveryQueries', () {
    test('matchesPublishedDiscoveryQuery accepts only published', () {
      expect(
        PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(
          ModerationConstants.moderationPublished,
        ),
        isTrue,
      );
      expect(
        PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(
          ModerationConstants.moderationRemoved,
        ),
        isFalse,
      );
      expect(
        PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(
          ModerationConstants.moderationUnderReview,
        ),
        isFalse,
      );
      expect(
        PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(null),
        isFalse,
      );
      expect(
        PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(''),
        isFalse,
      );
    });

    test(
      'public discovery filter is stricter than isPubliclyVisible for legacy',
      () {
        // Rules treat missing/empty as visible for direct gets, but a
        // rules-safe collection query must use equality on published only.
        expect(ModerationConstants.isPubliclyVisible(null), isTrue);
        expect(ModerationConstants.isPubliclyVisible(''), isTrue);
        expect(
          PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(null),
          isFalse,
        );
        expect(
          PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery(''),
          isFalse,
        );
      },
    );

    test(
      'moderationStatus field name stays stable for rules compatibility',
      () {
        expect(ModerationConstants.moderationStatusField, 'moderationStatus');
      },
    );
  });

  group('Discovery query shape (rules-compatible)', () {
    test('published filter excludes non-public statuses used in rules', () {
      const statuses = [
        ModerationConstants.moderationPublished,
        ModerationConstants.moderationUnderReview,
        ModerationConstants.moderationRemoved,
        '',
      ];
      final included = statuses
          .where(PodcastDiscoveryQueries.matchesPublishedDiscoveryQuery)
          .toList();
      expect(included, [ModerationConstants.moderationPublished]);
    });

    test('unbound discovery client filter keeps legacy + published only', () {
      expect(ModerationConstants.isPubliclyVisible(null), isTrue);
      expect(ModerationConstants.isPubliclyVisible(''), isTrue);
      expect(
        ModerationConstants.isPubliclyVisible(
          ModerationConstants.moderationPublished,
        ),
        isTrue,
      );
      expect(
        ModerationConstants.isPubliclyVisible(
          ModerationConstants.moderationRemoved,
        ),
        isFalse,
      );
      expect(
        ModerationConstants.isPubliclyVisible(
          ModerationConstants.moderationUnderReview,
        ),
        isFalse,
      );
    });
  });
}
