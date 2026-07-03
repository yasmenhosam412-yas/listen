import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

String publishedCategoryDisplayName(String category) {
  for (final genre in Genre.values) {
    if (genre.name == category) return genre.displayName;
  }
  for (final listeningCat in ListeningCategory.values) {
    if (listeningCat.name == category) return listeningCat.displayName;
  }
  return category;
}

class PublishedCategoryChips extends StatelessWidget {
  const PublishedCategoryChips({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<String?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : categories[index - 1];
          final isSelected = selectedCategory == category;
          final label = isAll
              ? AppTexts.all
              : publishedCategoryDisplayName(category!);

          return FilterChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (val) => onCategorySelected(val ? category : null),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : HomePageTheme.inkPrimary,
            ),
            selectedColor: AppColors.primary2,
            backgroundColor: HomePageTheme.canvas,
            side: BorderSide(
              color: isSelected
                  ? AppColors.primary2
                  : HomePageTheme.hairline,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          );
        },
      ),
    );
  }
}
