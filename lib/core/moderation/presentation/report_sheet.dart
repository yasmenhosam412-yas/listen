import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> showReportSheet({
  required BuildContext context,
  required String targetType,
  required String targetId,
  required String targetUserId,
  String? podcastId,
  String? titleOverride,
}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    Toasts.displayToast(AppTexts.loginRequiredForAction);
    return;
  }
  if (uid == targetUserId ||
      (targetType == ModerationConstants.targetTypePodcast &&
          uid == targetId)) {
    Toasts.displayToast(AppTexts.cannotReportOwnContent);
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return _ReportSheetBody(
        targetType: targetType,
        targetId: targetId,
        targetUserId: targetUserId,
        podcastId: podcastId,
        titleOverride: titleOverride,
      );
    },
  );
}

class _ReportSheetBody extends StatefulWidget {
  const _ReportSheetBody({
    required this.targetType,
    required this.targetId,
    required this.targetUserId,
    this.podcastId,
    this.titleOverride,
  });

  final String targetType;
  final String targetId;
  final String targetUserId;
  final String? podcastId;
  final String? titleOverride;

  @override
  State<_ReportSheetBody> createState() => _ReportSheetBodyState();
}

class _ReportSheetBodyState extends State<_ReportSheetBody> {
  String? _reason;
  final _detailsController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  String _reasonLabel(String key) {
    switch (key) {
      case 'inappropriate_content':
        return AppTexts.reportReasonInappropriate;
      case 'harassment_or_bullying':
        return AppTexts.reportReasonHarassment;
      case 'hate_speech':
        return AppTexts.reportReasonHateSpeech;
      case 'violence_or_dangerous':
        return AppTexts.reportReasonViolence;
      case 'sexual_content':
        return AppTexts.reportReasonSexual;
      case 'copyright_infringement':
        return AppTexts.reportReasonCopyright;
      case 'spam_or_misleading':
        return AppTexts.reportReasonSpam;
      case 'other':
        return AppTexts.reportReasonOther;
      default:
        return key;
    }
  }

  Future<void> _submit() async {
    if (_reason == null) {
      Toasts.displayToast(AppTexts.reportSelectReason);
      return;
    }
    setState(() => _submitting = true);
    try {
      await sl<ModerationService>().submitReport(
        targetType: widget.targetType,
        targetId: widget.targetId,
        targetUserId: widget.targetUserId,
        podcastId: widget.podcastId,
        reason: _reason!,
        details: _detailsController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      Toasts.displayToast(AppTexts.reportSubmittedSuccess);
    } on ModerationException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      Toasts.displayToast(_mapError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      Toasts.displayToast(AppTexts.unexpectedError);
    }
  }

  String _mapError(ModerationException e) {
    switch (e.code) {
      case 'duplicate_report':
        return AppTexts.reportAlreadySubmitted;
      case 'self_report':
        return AppTexts.cannotReportOwnContent;
      case 'unauthenticated':
        return AppTexts.loginRequiredForAction;
      case 'invalid_reason':
        return AppTexts.reportSelectReason;
      case 'forged_ownership':
      case 'invalid_target':
        return AppTexts.unexpectedError;
      default:
        return AppTexts.unexpectedError;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final title =
        widget.titleOverride ??
        (widget.targetType == ModerationConstants.targetTypeUser
            ? AppTexts.reportUser
            : AppTexts.reportPodcast);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: HomePageTheme.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppTexts.reportSheetHint,
              style: TextStyle(
                fontSize: 13,
                color: HomePageTheme.inkMuted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            ...ModerationConstants.reportReasons.map((key) {
              final selected = _reason == key;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: selected
                      ? AppColors.primary2.withValues(alpha: 0.1)
                      : HomePageTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _submitting
                        ? null
                        : () => setState(() => _reason = key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary2
                              : HomePageTheme.hairline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: 20,
                            color: selected
                                ? AppColors.primary2
                                : HomePageTheme.inkMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _reasonLabel(key),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: HomePageTheme.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            Text(
              AppTexts.reportDetailsOptional,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: AppTexts.reportDetailsHint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary2,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      AppTexts.submitReport,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
