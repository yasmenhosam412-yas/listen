import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class QuranHeader extends StatelessWidget {
  const QuranHeader({
    super.key,
    required this.surahCount,
    required this.onOpenTools,
    required this.onOpenMushaf,
  });

  final int surahCount;
  final VoidCallback onOpenTools;
  final VoidCallback onOpenMushaf;

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: HomePageTheme.isDark
                ? const [Color(0xFF2A2118), Color(0xFF16130F)]
                : const [Color(0xFF2C241C), Color(0xFF1A1714)],
          ),
          boxShadow: HomePageTheme.heroShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$surahCount',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFFD78A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppTexts.quran,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
             Text(
              'القرآن الكريم',
              textDirection: ui.TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 36,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: Color(0xFFFFF6E8),
              ),
            ),
            if (!isArabic) ...[
              const SizedBox(height: 2),
              Text(
                AppTexts.holyQuran,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _HeaderAction(
                    icon: Icons.workspace_premium_rounded,
                    label: AppTexts.premiumQuranTools,
                    onTap: onOpenTools,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HeaderAction(
                    icon: Icons.auto_stories_rounded,
                    label: AppTexts.premiumMushafOpen,
                    filled: true,
                    onTap: onOpenMushaf,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? const Color(0xFF1A1714) : const Color(0xFFFFF6E8);
    return Material(
      color: filled
          ? const Color(0xFFFFD78A)
          : Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
