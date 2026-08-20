import 'dart:math' as math;

import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

EpisodeModel withLikeToggled(EpisodeModel episode) {
  if (episode.isLiked) {
    return episode.copyWith(
      isLiked: false,
      stats: episode.stats.copyWith(
        likesCount: math.max(0, episode.stats.likesCount - 1),
      ),
    );
  }
  return episode.copyWith(
    isLiked: true,
    stats: episode.stats.copyWith(likesCount: episode.stats.likesCount + 1),
  );
}

EpisodeModel withViewed(EpisodeModel episode) {
  return episode.copyWith(
    isViewed: true,
    stats: episode.stats.copyWith(
      listenersCount: episode.stats.listenersCount + 1,
    ),
  );
}

EpisodeModel withCommentResult(EpisodeModel episode, ReviewModel result) {
  final prev = episode.reviews ?? <ReviewModel>[];
  final hadSameUserReview = prev.any((r) => r.userId == result.userId);
  ReviewModel? previousMine;
  for (final review in prev) {
    if (review.userId == result.userId) {
      previousMine = review;
      break;
    }
  }
  final resultWithReply = ReviewModel(
    userId: result.userId,
    username: result.username,
    rating: result.rating,
    comment: result.comment,
    talkerReply: previousMine?.talkerReply ?? result.talkerReply,
    replyAtMs: previousMine?.replyAtMs ?? result.replyAtMs,
  );
  final withoutMine = prev.where((r) => r.userId != result.userId).toList();
  return episode.copyWith(
    isReviewed: true,
    isCommented: true,
    reviews: [...withoutMine, resultWithReply],
    stats: episode.stats.copyWith(
      commentsCount: hadSameUserReview
          ? episode.stats.commentsCount
          : episode.stats.commentsCount + 1,
      reviewsCount: hadSameUserReview
          ? episode.stats.reviewsCount
          : episode.stats.reviewsCount + 1,
    ),
  );
}
