import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';

import 'home_page_theme.dart';
import 'home_section_header.dart';

class HomeCategoryKeywords extends StatelessWidget {
  const HomeCategoryKeywords({super.key, required this.onKeywordTap});

  final ValueChanged<ListeningCategory> onKeywordTap;

  @override
  Widget build(BuildContext context) {
    final categories = ListeningCategory.values;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: HomeSectionHeader(title: AppTexts.browseByCategory),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.only(end: 12),
              physics: const BouncingScrollPhysics(),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = categories[index];
                return _KeywordChip(
                  label: category.arabicName,
                  onTap: () => onKeywordTap(category),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _KeywordChip extends StatelessWidget {
  const _KeywordChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary2.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            label,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
