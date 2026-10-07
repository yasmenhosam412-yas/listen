import 'dart:async';

import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';

void pushDailyHeadToHead({
  required String challengeId,
  required String hostId,
  required String hostName,
  required String opponentId,
  required String opponentName,
  required int target,
  required int durationHours,
}) {
  unawaited(
    NotificationService().notifyDailyHeadToHead(
      challengeId: challengeId,
      hostId: hostId,
      hostName: hostName,
      opponentId: opponentId,
      opponentName: opponentName,
      target: target,
      durationHours: durationHours,
    ),
  );
}

void pushChallengeInvite({
  required String recipientId,
  required String challengeId,
  required String hostName,
}) {
  unawaited(
    NotificationService().notifyChallenge(
      kind: 'challenge_invite',
      recipientId: recipientId,
      challengeId: challengeId,
      title: AppTexts.challengeNotifInviteTitle,
      body: AppTexts.challengeNotifInviteBody(hostName),
    ),
  );
}

void pushChallengeAccepted({
  required String recipientId,
  required String challengeId,
  required String opponentName,
}) {
  unawaited(
    NotificationService().notifyChallenge(
      kind: 'challenge_accepted',
      recipientId: recipientId,
      challengeId: challengeId,
      title: AppTexts.challengeNotifAcceptedTitle,
      body: AppTexts.challengeNotifAcceptedBody(opponentName),
    ),
  );
}

void pushChallengeDeclined({
  required String recipientId,
  required String challengeId,
  required String opponentName,
}) {
  unawaited(
    NotificationService().notifyChallenge(
      kind: 'challenge_declined',
      recipientId: recipientId,
      challengeId: challengeId,
      title: AppTexts.challengeNotifDeclinedTitle,
      body: AppTexts.challengeNotifDeclinedBody(opponentName),
    ),
  );
}

void pushChallengeCancelled({
  required String recipientId,
  required String challengeId,
  required String hostName,
}) {
  unawaited(
    NotificationService().notifyChallenge(
      kind: 'challenge_cancelled',
      recipientId: recipientId,
      challengeId: challengeId,
      title: AppTexts.challengeNotifCancelledTitle,
      body: AppTexts.challengeNotifCancelledBody(hostName),
    ),
  );
}

void pushChallengeCompleted({
  required String recipientId,
  required String challengeId,
  required String winnerId,
  required String rivalName,
}) {
  final String title;
  final String body;
  if (winnerId.isEmpty) {
    title = AppTexts.challengeNotifDrawTitle;
    body = AppTexts.challengeNotifDrawBody(rivalName);
  } else if (winnerId == recipientId) {
    title = AppTexts.challengeNotifWonTitle;
    body = AppTexts.challengeNotifWonBody(rivalName);
  } else {
    title = AppTexts.challengeNotifLostTitle;
    body = AppTexts.challengeNotifLostBody(rivalName);
  }
  unawaited(
    NotificationService().notifyChallenge(
      kind: 'challenge_completed',
      recipientId: recipientId,
      challengeId: challengeId,
      title: title,
      body: body,
    ),
  );
}
