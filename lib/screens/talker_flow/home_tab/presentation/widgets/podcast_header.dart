import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PodcastHeader extends StatelessWidget implements PreferredSizeWidget {
  final bool hasPodcast;
  final bool isEditing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onCancelEdit;

  const PodcastHeader({
    super.key,
    required this.hasPodcast,
    this.isEditing = false,
    required this.onEdit,
    required this.onDelete,
    this.onCancelEdit,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  String get _title {
    if (isEditing) return AppTexts.updateChannel;
    if (hasPodcast) return AppTexts.publishPodcastEpisode;
    return AppTexts.createChannel;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(
          children: [
            if (isEditing)
              _HeaderIconButton(
                icon: Icons.arrow_back,
                color: HomePageTheme.inkPrimary,
                onTap: onCancelEdit ?? () {},
              ),
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primary2],
                ),
              ),
              child: Icon(
                hasPodcast || isEditing
                    ? Icons.mic_rounded
                    : Icons.podcasts_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  Text(
                    AppTexts.appNameStudio,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (hasPodcast && !isEditing) ...[
              _HeaderIconButton(
                icon: Icons.edit_note_rounded,
                color: AppColors.primary2,
                onTap: onEdit,
              ),
              _HeaderIconButton(
                icon: Icons.delete_outline_rounded,
                color: Colors.redAccent,
                onTap: onDelete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}
