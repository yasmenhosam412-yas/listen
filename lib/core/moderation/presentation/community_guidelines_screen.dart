import 'package:flutter/material.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class CommunityGuidelinesScreen extends StatelessWidget {
  const CommunityGuidelinesScreen({super.key, this.showAcceptButton = false});

  final bool showAcceptButton;

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      appBar: AppBar(
        backgroundColor: HomePageTheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          AppTexts.communityGuidelines,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(
            rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
            color: HomePageTheme.inkPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            AppTexts.communityGuidelinesIntro,
            style: TextStyle(
              color: HomePageTheme.inkPrimary,
              height: 1.45,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          _GuidelineBullet(AppTexts.guidelineOwnContent),
          _GuidelineBullet(AppTexts.guidelineNoIllegal),
          _GuidelineBullet(AppTexts.guidelineNoHate),
          _GuidelineBullet(AppTexts.guidelineNoHarassment),
          _GuidelineBullet(AppTexts.guidelineNoSexualExploitation),
          _GuidelineBullet(AppTexts.guidelineNoSpam),
          _GuidelineBullet(AppTexts.guidelineReportAbuse),
          const SizedBox(height: 20),
          Text(
            AppTexts.contactDeveloper,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppTexts.contactDeveloperHint,
            style: TextStyle(color: HomePageTheme.inkMuted, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    _open('mailto:${ModerationConstants.contactEmail}'),
                icon: const Icon(Icons.email_outlined, size: 18),
                label: Text(AppTexts.contactEmail),
              ),
              OutlinedButton.icon(
                onPressed: () => _open(ModerationConstants.contactUrl),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(AppTexts.contactPage),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    _open(ModerationConstants.communityGuidelinesUrl),
                icon: const Icon(Icons.public_rounded, size: 18),
                label: Text(AppTexts.viewFullGuidelines),
              ),
            ],
          ),
          if (showAcceptButton) ...[
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary2,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                AppTexts.acceptGuidelines,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuidelineBullet extends StatelessWidget {
  const _GuidelineBullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 18,
              color: AppColors.primary2,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: HomePageTheme.inkPrimary.withValues(alpha: 0.85),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
