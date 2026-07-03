import 'package:flutter/material.dart';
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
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
              ActionChip(
                label: Text(AppTexts.clearFilters),
                onPressed: onClearFilters,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary2,
                ),
                backgroundColor: HomePageTheme.surface,
                side: BorderSide(color: AppColors.primary2.withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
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
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : HomePageTheme.inkPrimary,
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? Colors.white : HomePageTheme.inkPrimary,
      ),
      selectedColor: AppColors.primary2,
      backgroundColor: HomePageTheme.surface,
      side: BorderSide(
        color: selected ? AppColors.primary2 : HomePageTheme.hairline,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
