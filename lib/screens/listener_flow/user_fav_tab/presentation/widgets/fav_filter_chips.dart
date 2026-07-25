import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavFilterChips extends StatelessWidget {
  const FavFilterChips({
    super.key,
    required this.quranOnly,
    required this.hasActiveFilters,
    required this.onQuranOnlyChanged,
    required this.onClearFilters,
  });

  final bool quranOnly;
  final bool hasActiveFilters;
  final ValueChanged<bool> onQuranOnlyChanged;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          children: [
            _Chip(
              label: AppTexts.favoritesAll,
              icon: Icons.grid_view_rounded,
              selected: !quranOnly,
              onTap: () => onQuranOnlyChanged(false),
            ),
            const SizedBox(width: 8),
            _Chip(
              label: AppTexts.quranOnly,
              icon: Icons.menu_book_rounded,
              selected: quranOnly,
              onTap: () => onQuranOnlyChanged(true),
            ),
            if (hasActiveFilters) ...[
              const SizedBox(width: 8),
              _Chip(
                label: AppTexts.clearFilters,
                icon: Icons.filter_alt_off_rounded,
                selected: false,
                outlined: true,
                onTap: onClearFilters,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: selected
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  )
                : null,
            color: selected
                ? null
                : (outlined ? Colors.transparent : HomePageTheme.surface),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (outlined
                      ? AppColors.primary2.withValues(alpha: 0.45)
                      : AppColors.primary2.withValues(alpha: 0.22)),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected
                    ? Colors.white
                    : (outlined
                        ? AppColors.primary2
                        : AppColors.primary2.withValues(alpha: 0.9)),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : (outlined
                          ? AppColors.primary2
                          : HomePageTheme.inkPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
