import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';

class SuggestionsList extends StatelessWidget {
  final List<String> suggestions;
  final String selectedTopic;
  final Function(String) onTopicSelected;

  const SuggestionsList({
    super.key,
    required this.suggestions,
    required this.selectedTopic,
    required this.onTopicSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final suggestion = suggestions[index];
          final translatedSuggestion = suggestion.tr();
          final isSelected = selectedTopic == translatedSuggestion;
          return GestureDetector(
            onTap: () => onTopicSelected(translatedSuggestion),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary2 : Colors.white,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: isSelected ? AppColors.primary2 : Colors.grey[300]!,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primary2.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  translatedSuggestion,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.grey[700],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
