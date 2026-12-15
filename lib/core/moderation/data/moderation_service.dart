import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/moderation/models/report_model.dart';
import 'package:liste/core/moderation/report_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ModerationException implements Exception {
  final String code;
  final String message;

  const ModerationException(this.code, this.message);

  @override
  String toString() => message;
}

/// UGC safety API for Spark (no Cloud Functions).
/// Reports/blocks/deletion run on the client; privileges are enforced by
/// Firestore Security Rules. Moderators must have `users/{uid}.role` set in
/// the Firebase Console (clients cannot self-assign role).
class ModerationService {
  ModerationService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final UgcSafetyValidator _validator = const UgcSafetyValidator();

  static const _guidelinesPrefKey = 'community_guidelines_accepted_v1';

  String? get currentUserId => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection(ModerationConstants.reportsCollection);

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _firestore.collection(ModerationConstants.usersCollection).doc(uid);

  CollectionReference<Map<String, dynamic>> _blockedCol(String uid) =>
      _userRef(uid).collection(ModerationConstants.blockedUsersSubcollection);

  Future<void> submitReport({
    required String targetType,
    required String targetId,
    required String targetUserId,
    required String reason,
    String details = '',
    String? podcastId,
  }) async {
    final reporterId = currentUserId;
    final precheck = _validator.validateReport(
      reporterId: reporterId,
      targetType: targetType,
      targetId: targetId,
      targetUserId: targetUserId,
      reason: reason,
    );
    if (!precheck.isValid) {
      throw _mapReportValidation(precheck.error!);
    }

    final docId = ModerationConstants.reportDocId(
      reporterId: reporterId!,
      targetType: targetType,
      targetId: targetId,
    );
    final existing = await _reports.doc(docId).get();
    final hasActiveDuplicate =
        existing.exists &&
        (existing.data()?['status'] ?? ModerationConstants.statusActive)
                .toString() ==
            ModerationConstants.statusActive;
    final duplicateCheck = _validator.validateReport(
      reporterId: reporterId,
      targetType: targetType,
      targetId: targetId,
      targetUserId: targetUserId,
      reason: reason,
      hasActiveDuplicate: hasActiveDuplicate,
    );
    if (!duplicateCheck.isValid) {
      throw _mapReportValidation(duplicateCheck.error!);
    }

    await _assertReportTargetOwnership(
      targetType: targetType,
      targetId: targetId,
      targetUserId: targetUserId,
      podcastId: podcastId,
    );

    final resolvedPodcastId =
        podcastId ??
        (targetType == ModerationConstants.targetTypePodcast
            ? targetId
            : targetType == ModerationConstants.targetTypeEpisode
            ? targetUserId
            : null);

    final report = ReportModel(
      id: docId,
      reporterId: reporterId,
      targetType: targetType,
      targetId: targetId,
      targetUserId: targetUserId,
      podcastId: resolvedPodcastId,
      reason: reason,
      details: details,
    );

    final existingStatus = (existing.data()?['status'] ?? '').toString();
    if (existing.exists &&
        (existingStatus == ModerationConstants.statusDismissed ||
            existingStatus == ModerationConstants.statusActioned)) {
      // Re-open previously resolved report (rules allow; active duplicates blocked).
      await _reports.doc(docId).update({
        'status': ModerationConstants.statusActive,
        'reason': reason,
        'details': details.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (resolvedPodcastId != null) 'podcastId': resolvedPodcastId,
      });
      return;
    }

    await _reports.doc(docId).set(report.toCreateJson());
  }

  /// Server rules also validate; this fails fast and keeps payloads honest.
  Future<void> _assertReportTargetOwnership({
    required String targetType,
    required String targetId,
    required String targetUserId,
    String? podcastId,
  }) async {
    if (targetType == ModerationConstants.targetTypeUser) {
      if (targetId != targetUserId) {
        throw const ModerationException(
          'forged_ownership',
          'Report target ownership mismatch',
        );
      }
      return;
    }
    if (targetType == ModerationConstants.targetTypePodcast) {
      if (targetId != targetUserId) {
        throw const ModerationException(
          'forged_ownership',
          'Podcast report owner mismatch',
        );
      }
      final snap = await _firestore
          .collection(ModerationConstants.podcastsCollection)
          .doc(targetId)
          .get();
      if (!snap.exists) {
        throw const ModerationException('invalid_target', 'Podcast not found');
      }
      return;
    }
    if (targetType == ModerationConstants.targetTypeEpisode) {
      final ownerId = (podcastId ?? targetUserId).trim();
      if (ownerId.isEmpty || ownerId != targetUserId) {
        throw const ModerationException(
          'forged_ownership',
          'Episode report owner mismatch',
        );
      }
      final snap = await _firestore
          .collection(ModerationConstants.podcastsCollection)
          .doc(ownerId)
          .collection('episodes_published')
          .doc(targetId)
          .get();
      if (!snap.exists) {
        throw const ModerationException('invalid_target', 'Episode not found');
      }
    }
  }

  Future<void> reportPodcast({
    required String podcastId,
    required String ownerUserId,
    required String reason,
    String details = '',
  }) {
    return submitReport(
      targetType: ModerationConstants.targetTypePodcast,
      targetId: podcastId,
      targetUserId: ownerUserId,
      podcastId: podcastId,
      reason: reason,
      details: details,
    );
  }

  Future<void> reportUser({
    required String userId,
    required String reason,
    String details = '',
  }) {
    return submitReport(
      targetType: ModerationConstants.targetTypeUser,
      targetId: userId,
      targetUserId: userId,
      reason: reason,
      details: details,
    );
  }

  Future<void> blockUser(String blockedUserId) async {
    final uid = currentUserId;
    final validation = _validator.validateBlock(
      currentUserId: uid,
      blockedUserId: blockedUserId,
    );
    if (!validation.isValid) {
      throw validation.error == ReportValidationError.selfReport
          ? const ModerationException('self_block', 'Cannot block yourself')
          : validation.error == ReportValidationError.unauthenticated
          ? const ModerationException(
              'unauthenticated',
              'Authentication required',
            )
          : const ModerationException('invalid_target', 'Invalid user');
    }

    final target = blockedUserId.trim();
    await _blockedCol(uid!).doc(target).set({
      'blockedUserId': target,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  ModerationException _mapReportValidation(ReportValidationError error) {
    switch (error) {
      case ReportValidationError.unauthenticated:
        return const ModerationException(
          'unauthenticated',
          'Authentication required',
        );
      case ReportValidationError.invalidReason:
        return const ModerationException(
          'invalid_reason',
          'Invalid report reason',
        );
      case ReportValidationError.invalidTarget:
        return const ModerationException(
          'invalid_target',
          'Invalid report target',
        );
      case ReportValidationError.selfReport:
        return const ModerationException(
          'self_report',
          'Cannot report your own account or content',
        );
      case ReportValidationError.duplicateActive:
        return const ModerationException(
          'duplicate_report',
          'You already reported this content',
        );
    }
  }

  Future<void> unblockUser(String blockedUserId) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const ModerationException(
        'unauthenticated',
        'Authentication required',
      );
    }
    await _blockedCol(uid).doc(blockedUserId.trim()).delete();
  }

  Future<bool> isUserBlocked(String otherUserId) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty || otherUserId.isEmpty) return false;
    final snap = await _blockedCol(uid).doc(otherUserId).get();
    return snap.exists;
  }

  Future<bool> isBlockedEitherWay(String otherUserId) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty || otherUserId.isEmpty) return false;
    if (uid == otherUserId) return false;

    final results = await Future.wait([
      _blockedCol(uid).doc(otherUserId).get(),
      _blockedCol(otherUserId).doc(uid).get(),
    ]);
    return results.any((s) => s.exists);
  }

  Future<Set<String>> getBlockedUserIds() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return {};
    final snap = await _blockedCol(uid).get();
    return snap.docs.map((d) => d.id).toSet();
  }

  Future<Set<String>> getBlockedByUserIds() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return {};
    try {
      final snap = await _firestore
          .collectionGroup(ModerationConstants.blockedUsersSubcollection)
          .where('blockedUserId', isEqualTo: uid)
          .get();
      return snap.docs
          .map((d) => d.reference.parent.parent?.id)
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet();
    } catch (e) {
      if (kDebugMode) print('getBlockedByUserIds: $e');
      return {};
    }
  }

  Future<Set<String>> getAllBlockedRelationIds() async {
    final results = await Future.wait([
      getBlockedUserIds(),
      getBlockedByUserIds(),
    ]);
    return {...results[0], ...results[1]};
  }

  Stream<List<BlockedUserEntry>> watchBlockedUsers() {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      return Stream.value(const []);
    }
    return _blockedCol(
      uid,
    ).orderBy('createdAt', descending: true).snapshots().asyncMap((snap) async {
      final entries = <BlockedUserEntry>[];
      for (final doc in snap.docs) {
        String username = '';
        String image = '';
        try {
          final userSnap = await _userRef(doc.id).get();
          final data = userSnap.data();
          username = (data?['username'] ?? '').toString();
          image = (data?['image'] ?? '').toString();
        } catch (_) {}
        entries.add(
          BlockedUserEntry(
            userId: doc.id,
            username: username.isEmpty ? doc.id : username,
            image: image,
          ),
        );
      }
      return entries;
    });
  }

  Future<bool> hasAcceptedCommunityGuidelines() async {
    final uid = currentUserId;
    if (uid == null) return false;

    try {
      final snap = await _userRef(uid).get();
      final acceptedAt = snap.data()?['guidelinesAcceptedAt'];
      if (acceptedAt != null) return true;
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_guidelinesPrefKey:$uid') ?? false;
  }

  Future<void> acceptCommunityGuidelines() async {
    final uid = currentUserId;
    if (uid == null) {
      throw const ModerationException(
        'unauthenticated',
        'Authentication required',
      );
    }

    await _userRef(uid).set({
      'guidelinesAcceptedAt': FieldValue.serverTimestamp(),
      'guidelinesVersion': 1,
    }, SetOptions(merge: true));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_guidelinesPrefKey:$uid', true);
  }

  Future<bool> isCurrentUserModerator() async {
    final uid = currentUserId;
    if (uid == null) return false;
    try {
      final snap = await _userRef(uid).get();
      final role = (snap.data()?['role'] ?? '').toString();
      return role == ModerationConstants.roleModerator ||
          role == ModerationConstants.roleAdmin;
    } catch (_) {
      return false;
    }
  }

  /// Moderator-only (enforced by Firestore rules).
  Future<void> dismissReport(String reportId) async {
    await _assertModerator();
    final ref = _reports.doc(reportId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw const ModerationException('not_found', 'Report not found');
      }
      tx.update(ref, {
        'status': ModerationConstants.statusDismissed,
        'updatedAt': FieldValue.serverTimestamp(),
        'resolvedBy': currentUserId,
      });
      tx.set(
        _firestore
            .collection(ModerationConstants.moderationActionsCollection)
            .doc(),
        {
          'action': 'dismiss_report',
          'reportId': reportId,
          'moderatorId': currentUserId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    });
  }

  /// Moderator-only (enforced by Firestore rules).
  Future<void> removePodcast({
    required String podcastId,
    required String reportId,
    String notes = '',
  }) async {
    await _assertModerator();
    final podcastRef = _firestore
        .collection(ModerationConstants.podcastsCollection)
        .doc(podcastId);
    final reportRef = _reports.doc(reportId);

    await _firestore.runTransaction((tx) async {
      final podcastSnap = await tx.get(podcastRef);
      if (!podcastSnap.exists) {
        throw const ModerationException('not_found', 'Podcast not found');
      }
      final previous =
          (podcastSnap.data()?['moderationStatus'] ??
                  ModerationConstants.moderationPublished)
              .toString();
      tx.set(podcastRef, {
        'moderationStatus': ModerationConstants.moderationRemoved,
        'moderationUpdatedAt': FieldValue.serverTimestamp(),
        'moderationUpdatedBy': currentUserId,
        'previousModerationStatus': previous,
      }, SetOptions(merge: true));
      if ((await tx.get(reportRef)).exists) {
        tx.update(reportRef, {
          'status': ModerationConstants.statusActioned,
          'updatedAt': FieldValue.serverTimestamp(),
          'resolvedBy': currentUserId,
        });
      }
      tx.set(
        _firestore
            .collection(ModerationConstants.moderationActionsCollection)
            .doc(),
        {
          'action': 'remove_podcast',
          'reportId': reportId,
          'podcastId': podcastId,
          'moderatorId': currentUserId,
          'notes': notes.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    });
  }

  Future<void> restorePodcast({
    required String podcastId,
    String notes = '',
  }) async {
    await _assertModerator();
    final podcastRef = _firestore
        .collection(ModerationConstants.podcastsCollection)
        .doc(podcastId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(podcastRef);
      if (!snap.exists) {
        throw const ModerationException('not_found', 'Podcast not found');
      }
      tx.set(podcastRef, {
        'moderationStatus': ModerationConstants.moderationPublished,
        'moderationUpdatedAt': FieldValue.serverTimestamp(),
        'moderationUpdatedBy': currentUserId,
      }, SetOptions(merge: true));
      tx.set(
        _firestore
            .collection(ModerationConstants.moderationActionsCollection)
            .doc(),
        {
          'action': 'restore_podcast',
          'podcastId': podcastId,
          'moderatorId': currentUserId,
          'notes': notes.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    });
  }

  Future<void> _assertModerator() async {
    if (!await isCurrentUserModerator()) {
      throw const ModerationException(
        'permission_denied',
        'Moderator privileges required',
      );
    }
  }

  /// Full account deletion without Cloud Functions (Spark-compatible).
  ///
  /// Order:
  /// 1. Podcast tree (episodes → interactions/reviews/statistics/ratings →
  ///    episode docs → channel ratings / rss_notified → podcast doc)
  /// 2. Per-user Firestore docs/subcollections
  /// 3. Anonymize filed reports
  /// 4. User profile doc
  /// 5. Firebase Auth delete **only if every cleanup step succeeded**
  ///
  /// Retry-safe: missing docs are skipped; each step records failures without
  /// stopping siblings so a later retry can finish remaining data. Auth is
  /// never deleted while [failures] is non-empty.
  ///
  /// **Cloudinary (Spark):** media uploaded via unsigned presets is **not**
  /// destroyed here. There is no API secret in the Flutter app and no Spark
  /// Cloud Function that calls Cloudinary destroy. Assets may remain on
  /// Cloudinary until a trusted backend cleanup exists. See
  /// [cloudinaryAssetsRemainAfterAccountDeletion].
  Future<void> deleteAccountCompletely() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const ModerationException(
        'unauthenticated',
        'Authentication required',
      );
    }
    final uid = user.uid;
    final failures = <String>[];

    Future<void> step(String name, Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        failures.add('$name: $e');
        if (kDebugMode) print('account deletion step failed [$name]: $e');
      }
    }

    await step('podcast_tree', () => _deletePodcastTree(uid));
    await step('rss_feeds', () async {
      final rssRef = _firestore.collection('rss_feeds').doc(uid);
      if ((await rssRef.get()).exists) await rssRef.delete();
    });

    final userRef = _userRef(uid);
    await step(
      'blockedUsers',
      () => _deleteCollectionInBatches(userRef.collection('blockedUsers')),
    );
    await step(
      'published_flags',
      () => _deleteCollectionInBatches(userRef.collection('published_flags')),
    );
    await step(
      'show_wishlist',
      () => _deleteCollectionInBatches(userRef.collection('show_wishlist')),
    );

    await step(
      'favs',
      () => _deleteDocIfExists(_firestore.collection('favs').doc(uid)),
    );
    await step(
      'progresses',
      () => _deleteDocIfExists(_firestore.collection('progresses').doc(uid)),
    );
    await step(
      'completed',
      () => _deleteDocIfExists(_firestore.collection('completed').doc(uid)),
    );
    await step(
      'last_listen',
      () => _deleteDocIfExists(_firestore.collection('last_listen').doc(uid)),
    );
    await step('users_plans', () async {
      final planRef = _firestore.collection('users_plans').doc(uid);
      await _deleteCollectionInBatches(planRef.collection('episodes'));
      await _deleteDocIfExists(planRef);
    });
    await step('user_notices', () async {
      final noticesRef = _firestore.collection('user_notices').doc(uid);
      await _deleteCollectionInBatches(noticesRef.collection('items'));
      await _deleteDocIfExists(noticesRef);
    });

    await step('anonymize_reports', () async {
      final filed = await _reports.where('reporterId', isEqualTo: uid).get();
      for (final doc in filed.docs) {
        await doc.reference.update({
          'reporterId': 'deleted_user',
          'details': '',
          'updatedAt': FieldValue.serverTimestamp(),
          'anonymizedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    await step('user_profile', () => _deleteDocIfExists(userRef));

    if (failures.isNotEmpty) {
      throw ModerationException(
        'cleanup_failed',
        'Account data cleanup incomplete (${failures.length} step(s)). '
            'Auth was not deleted. Retry deletion. Details: ${failures.join('; ')}',
      );
    }

    // Auth delete only after required cleanup succeeded.
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw const ModerationException(
          'requires-recent-login',
          'Please sign in again to delete your account',
        );
      }
      throw ModerationException(e.code, e.message ?? 'Auth delete failed');
    }
  }

  /// True on Firebase Spark / client-only deletion: Cloudinary assets uploaded
  /// with unsigned presets remain after Auth + Firestore cleanup. Do not put
  /// the Cloudinary API secret in the app. Destroy requires a trusted backend
  /// (e.g. Blaze Functions or Supabase with the secret) — not implemented here.
  static const bool cloudinaryAssetsRemainAfterAccountDeletion = true;

  Future<void> _deleteDocIfExists(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    if ((await ref.get()).exists) {
      await ref.delete();
    }
  }

  Future<void> _deletePodcastTree(String userId) async {
    final podcastRef = _firestore
        .collection(ModerationConstants.podcastsCollection)
        .doc(userId);
    final episodes = await podcastRef.collection('episodes_published').get();
    for (final episodeDoc in episodes.docs) {
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection('interactions'),
      );
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection('reviews'),
      );
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection('statistics'),
      );
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection('ratings'),
      );
      await episodeDoc.reference.delete();
    }
    await _deleteCollectionInBatches(podcastRef.collection('ratings'));
    await _deleteCollectionInBatches(
      podcastRef.collection('rss_notified_episodes'),
    );
    if ((await podcastRef.get()).exists) {
      await podcastRef.delete();
    }
  }

  Future<void> _deleteCollectionInBatches(
    CollectionReference<Map<String, dynamic>> collectionRef, {
    int batchSize = 200,
  }) async {
    while (true) {
      final snapshot = await collectionRef.limit(batchSize).get();
      if (snapshot.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}

class BlockedUserEntry {
  final String userId;
  final String username;
  final String image;

  const BlockedUserEntry({
    required this.userId,
    required this.username,
    this.image = '',
  });
}
