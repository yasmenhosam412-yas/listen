import 'package:flutter_test/flutter_test.dart';
import 'package:liste/core/moderation/episode_interaction_policy.dart';

void main() {
  group('EpisodeInteractionPolicy completions', () {
    test('first completion should apply', () {
      expect(EpisodeInteractionPolicy.shouldApplyCompletion(null), isTrue);
      expect(EpisodeInteractionPolicy.shouldApplyCompletion({}), isTrue);
      expect(
        EpisodeInteractionPolicy.shouldApplyCompletion({'completed': false}),
        isTrue,
      );
    });

    test('second completion / retry is idempotent', () {
      expect(
        EpisodeInteractionPolicy.shouldApplyCompletion({'completed': true}),
        isFalse,
      );
    });
  });

  group('EpisodeInteractionPolicy like/view', () {
    test('view and like apply once', () {
      expect(EpisodeInteractionPolicy.shouldApplyView(null), isTrue);
      expect(
        EpisodeInteractionPolicy.shouldApplyView({'viewed': true}),
        isFalse,
      );
      expect(EpisodeInteractionPolicy.shouldApplyLike(null), isTrue);
      expect(
        EpisodeInteractionPolicy.shouldApplyLike({'liked': true}),
        isFalse,
      );
    });

    test('unlike only when previously liked', () {
      expect(EpisodeInteractionPolicy.shouldApplyUnlike(null), isFalse);
      expect(
        EpisodeInteractionPolicy.shouldApplyUnlike({'liked': false}),
        isFalse,
      );
      expect(
        EpisodeInteractionPolicy.shouldApplyUnlike({'liked': true}),
        isTrue,
      );
    });
  });

  group('EpisodeInteractionPolicy review counters', () {
    test('only first review increments counters', () {
      expect(
        EpisodeInteractionPolicy.shouldIncrementReviewCounters(null),
        isTrue,
      );
      expect(
        EpisodeInteractionPolicy.shouldIncrementReviewCounters({
          'reviewed': true,
        }),
        isFalse,
      );
    });
  });

  group('EpisodeInteractionPolicy channel rating delta', () {
    test('first rating increases count by 1 and sum by rating', () {
      expect(
        EpisodeInteractionPolicy.ratingDelta(
          previousRating: 0,
          nextRating: 4.5,
        ),
        4.5,
      );
      expect(
        EpisodeInteractionPolicy.ratingCountDelta(hadRatedBefore: false),
        1,
      );
    });

    test('rating change uses difference only; count unchanged', () {
      expect(
        EpisodeInteractionPolicy.ratingDelta(
          previousRating: 4.5,
          nextRating: 3.0,
        ),
        -1.5,
      );
      expect(
        EpisodeInteractionPolicy.ratingCountDelta(hadRatedBefore: true),
        0,
      );
    });
  });
}
