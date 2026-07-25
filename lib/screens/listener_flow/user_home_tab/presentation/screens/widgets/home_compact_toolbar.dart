import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

import '../../../data/models/popular_content_model.dart';
import 'home_page_theme.dart';

class HomeCompactToolbar extends StatelessWidget {
  const HomeCompactToolbar({
    super.key,
    required this.isEnglish,
    required this.onToggleLanguage,
    required this.onSelectNew,
  });

  final bool isEnglish;
  final VoidCallback onToggleLanguage;
  final void Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: HomePageTheme.surface.withValues(alpha: 0.94),
        border: Border(bottom: BorderSide(color: HomePageTheme.hairline)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primary2],
              ),
            ),
            child: const Icon(
              Icons.headphones_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            AppTexts.podcasts,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const Spacer(),
          _LangToggle(isEnglish: isEnglish, onTap: onToggleLanguage),
          _ToolbarIconButton(
            icon: Icons.search_rounded,
            tooltip: AppTexts.search,
            onTap: () {
              context.pushNamed(
                Routes.search,
                extra: {
                  'new': onSelectNew,
                  'lang': isEnglish ? 'ENGLISH' : 'ARABIC',
                },
              );
            },
          ),
          ValueListenableBuilder<int>(
            valueListenable: NotificationService.unreadCountNotifier,
            builder: (context, unreadCount, _) {
              return _ToolbarIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: AppTexts.allNotifications,
                badge: unreadCount,
                onTap: () => context.pushNamed(Routes.notifications),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LangToggle extends StatelessWidget {
  const _LangToggle({required this.isEnglish, required this.onTap});

  final bool isEnglish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Material(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            child: Text(
              isEnglish ? 'EN' : 'AR',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: AppColors.primary2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.badge = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Material(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Tooltip(
            message: tooltip ?? '',
            child: SizedBox(
              width: 40,
              height: 40,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Icon(icon, size: 22, color: HomePageTheme.inkPrimary),
                  if (badge > 0)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 14,
                          minHeight: 14,
                        ),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
