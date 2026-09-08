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
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 20, bottom: 10),
            child: HomeSectionHeader(title: AppTexts.quranBrowseByJuz),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.only(end: 20),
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
        borderRadius: BorderRadius.circular(99),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: selected ? AppColors.amberTwo : HomePageTheme.surface,
            border: Border.all(
              color: selected ? AppColors.amberTwo : HomePageTheme.hairline,
            ),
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
