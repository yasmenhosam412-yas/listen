import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';

/// Listener / talker / writer toggle used on login and signup.
class AuthRoleSelector extends StatelessWidget {
  const AuthRoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.accent = AppColors.primary,
    this.accentSecondary = AppColors.primary2,
  });

  final UserType selected;
  final ValueChanged<UserType> onChanged;
  final Color accent;
  final Color accentSecondary;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.06),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleTab(
              label: AppTexts.roleListener,
              icon: Icons.headphones_rounded,
              selected: selected == UserType.listener,
              accent: accent,
              accentSecondary: accentSecondary,
              onTap: () => onChanged(UserType.listener),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _RoleTab(
              label: AppTexts.roleTalker,
              icon: Icons.mic_rounded,
              selected: selected == UserType.talker,
              accent: accent,
              accentSecondary: accentSecondary,
              onTap: () => onChanged(UserType.talker),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _RoleTab(
              label: AppTexts.roleWriter,
              icon: Icons.article_outlined,
              selected: selected == UserType.writer,
              accent: accent,
              accentSecondary: accentSecondary,
              onTap: () => onChanged(UserType.writer),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleTab extends StatelessWidget {
  const _RoleTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.accentSecondary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final Color accentSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: selected
            ? LinearGradient(
                colors: [accent, accentSecondary],
              )
            : null,
        boxShadow: selected
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.30),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: selected
                      ? Colors.white
                      : (isDark ? Colors.white54 : Colors.black45),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.font14White.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? Colors.white
                        : (isDark ? Colors.white60 : Colors.black54),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
