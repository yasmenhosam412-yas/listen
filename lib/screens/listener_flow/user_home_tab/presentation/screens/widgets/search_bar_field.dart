import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class SearchBarField extends StatelessWidget {
  const SearchBarField({
    super.key,
    required this.controller,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
    this.onSubmitted,
    this.heroTag = 'search_bar',
  });

  final TextEditingController controller;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<String>? onSubmitted;
  final Object heroTag;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Hero(
        tag: heroTag,
        child: Material(
          color: Colors.transparent,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: onSubmitted,
            autofocus: true,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: HomePageTheme.inkPrimary,
            ),
            decoration: InputDecoration(
              hintText: AppTexts.search,
              hintStyle: TextStyle(
                color: HomePageTheme.inkPrimary.withValues(alpha: 0.4),
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: HomePageTheme.inkPrimary.withValues(alpha: 0.45),
              ),
              suffixIcon: hasText
                  ? IconButton(
                      onPressed: onClear,
                      icon: Icon(
                        Icons.close_rounded,
                        color: HomePageTheme.inkPrimary.withValues(alpha: 0.45),
                      ),
                    )
                  : null,
              filled: true,
              fillColor: HomePageTheme.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: HomePageTheme.hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: HomePageTheme.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.primary2, width: 1.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
