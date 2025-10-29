import 'package:flutter/material.dart';

import '../../../../../../core/utils/app_colors.dart';
import '../../../../../../core/utils/app_text_styles.dart';
import '../../../../../../core/utils/enums.dart';

class PodcastChips extends StatelessWidget {
  final ListeningCategory selectedCategory;
  final Function(ListeningCategory) selectCategory;

  const PodcastChips({
    super.key,
    required this.selectedCategory,
    required this.selectCategory,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ListeningCategory.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = ListeningCategory.values[index];
          final isSelected = category == selectedCategory;
          return ChoiceChip(
            label: Text(category.displayName),
            selected: isSelected,
            onSelected: (_) => selectCategory(category),
            selectedColor: AppColors.primary,
            showCheckmark: false,
            backgroundColor: Colors.grey[200],
            labelStyle: AppTextStyles.font14Black.copyWith(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          );
        },
      ),
    );
  }
}
