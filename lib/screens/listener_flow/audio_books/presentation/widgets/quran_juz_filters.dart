import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';
import 'package:quran/quran.dart' as quran;

/// Horizontal Juz filters for the Quran tab.
class QuranJuzFilters extends StatelessWidget {
  const QuranJuzFilters({
    super.key,
    required this.selectedJuz,
    required this.onSelected,
  });

  /// `null` = all surahs.
  final int? selectedJuz;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16, bottom: 10),
            child: HomeSectionHeader(title: AppTexts.quranBrowseByJuz),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.only(end: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: quran.totalJuzCount + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _JuzChip(
                    label: AppTexts.quranJuzAll,
                    selected: selectedJuz == null,
                    onTap: () => onSelected(null),
                  );
                }
                final juz = index;
                return _JuzChip(
                  label: AppTexts.quranJuzN(juz),
                  selected: selectedJuz == juz,
                  onTap: () => onSelected(juz),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _JuzChip extends StatelessWidget {
  const _JuzChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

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
            color: selected ? null : HomePageTheme.surface,
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : AppColors.primary2.withValues(alpha: 0.22),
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
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : HomePageTheme.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
