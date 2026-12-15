/// Shared constants for UGC safety / App Store Guideline 1.2.
class ModerationConstants {
  ModerationConstants._();

  static const String reportsCollection = 'reports';
  static const String moderationActionsCollection = 'moderationActions';
  static const String blockedUsersSubcollection = 'blockedUsers';
  static const String usersCollection = 'users';
  static const String podcastsCollection = 'podcasts';

  static const String targetTypePodcast = 'podcast';
  static const String targetTypeUser = 'user';
  static const String targetTypeEpisode = 'episode';

  static const String statusActive = 'active';
  static const String statusDismissed = 'dismissed';
  static const String statusActioned = 'actioned';

  static const String moderationStatusField = 'moderationStatus';

  static const String moderationPublished = 'published';
  static const String moderationUnderReview = 'under_review';
  static const String moderationRemoved = 'removed';

  static const String roleModerator = 'moderator';
  static const String roleAdmin = 'admin';

  static const String contactEmail = 'yasmenhosam412@gmail.com';
  static const String communityGuidelinesUrl =
      'https://liste-2556d.web.app/community-guidelines.html';
  static const String contactUrl = 'https://liste-2556d.web.app/contact.html';
  static const String privacyUrl =
      'https://liste-2556d.web.app/privacy-policy.html';

  static const List<String> reportReasons = [
    'inappropriate_content',
    'harassment_or_bullying',
    'hate_speech',
    'violence_or_dangerous',
    'sexual_content',
    'copyright_infringement',
    'spam_or_misleading',
    'other',
  ];

  static bool isValidReportReason(String reason) =>
      reportReasons.contains(reason);

  static String reportDocId({
    required String reporterId,
    required String targetType,
    required String targetId,
  }) => '${reporterId}_${targetType}_$targetId';

  /// Treat missing status as published for backward compatibility.
  static bool isPubliclyVisible(String? moderationStatus) {
    final status = (moderationStatus ?? moderationPublished).trim();
    if (status.isEmpty) return true;
    return status == moderationPublished;
  }
}
