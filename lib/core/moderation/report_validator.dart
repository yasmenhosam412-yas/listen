import 'package:liste/core/moderation/moderation_constants.dart';

enum ReportValidationError {
  unauthenticated,
  invalidReason,
  invalidTarget,
  selfReport,
  duplicateActive,
}

class ReportValidationResult {
  final ReportValidationError? error;

  const ReportValidationResult.ok() : error = null;
  const ReportValidationResult.fail(this.error);

  bool get isValid => error == null;
}

class BlockValidationResult {
  final ReportValidationError? error;

  const BlockValidationResult.ok() : error = null;
  const BlockValidationResult.fail(this.error);

  bool get isValid => error == null;
}

/// Pure validation used by [ModerationService] and unit tests.
class UgcSafetyValidator {
  const UgcSafetyValidator();

  ReportValidationResult validateReport({
    required String? reporterId,
    required String targetType,
    required String targetId,
    required String targetUserId,
    required String reason,
    bool hasActiveDuplicate = false,
  }) {
    if (reporterId == null || reporterId.isEmpty) {
      return const ReportValidationResult.fail(
        ReportValidationError.unauthenticated,
      );
    }
    if (!ModerationConstants.isValidReportReason(reason)) {
      return const ReportValidationResult.fail(
        ReportValidationError.invalidReason,
      );
    }
    if (targetId.trim().isEmpty || targetUserId.trim().isEmpty) {
      return const ReportValidationResult.fail(
        ReportValidationError.invalidTarget,
      );
    }
    if (reporterId == targetUserId) {
      return const ReportValidationResult.fail(
        ReportValidationError.selfReport,
      );
    }
    if (targetType == ModerationConstants.targetTypePodcast &&
        reporterId == targetId) {
      return const ReportValidationResult.fail(
        ReportValidationError.selfReport,
      );
    }
    // Client payload must not forge owner ids (rules also enforce).
    if (targetType == ModerationConstants.targetTypePodcast ||
        targetType == ModerationConstants.targetTypeUser) {
      if (targetId.trim() != targetUserId.trim()) {
        return const ReportValidationResult.fail(
          ReportValidationError.invalidTarget,
        );
      }
    }
    if (hasActiveDuplicate) {
      return const ReportValidationResult.fail(
        ReportValidationError.duplicateActive,
      );
    }
    return const ReportValidationResult.ok();
  }

  BlockValidationResult validateBlock({
    required String? currentUserId,
    required String blockedUserId,
  }) {
    if (currentUserId == null || currentUserId.isEmpty) {
      return const BlockValidationResult.fail(
        ReportValidationError.unauthenticated,
      );
    }
    if (blockedUserId.trim().isEmpty) {
      return const BlockValidationResult.fail(
        ReportValidationError.invalidTarget,
      );
    }
    if (currentUserId == blockedUserId.trim()) {
      return const BlockValidationResult.fail(ReportValidationError.selfReport);
    }
    return const BlockValidationResult.ok();
  }

  bool shouldIncludeInDiscovery({
    required String? moderationStatus,
    required String publisherId,
    required Set<String> blockedRelationIds,
  }) {
    if (!ModerationConstants.isPubliclyVisible(moderationStatus)) {
      return false;
    }
    if (blockedRelationIds.contains(publisherId)) {
      return false;
    }
    return true;
  }
}
