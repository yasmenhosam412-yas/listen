import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/enums.dart';

/// Elevated glass card that wraps auth form sections.
class AuthFormCard extends StatelessWidget {
  const AuthFormCard({
    super.key,
    required this.child,
    this.accent = AppColors.primary,
  });

  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.92),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : accent.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.35)
                : accent.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Section label with accent icon and trailing divider.
class AuthSectionHeader extends StatelessWidget {
  const AuthSectionHeader({
    super.key,
    required this.label,
    this.icon,
    this.accent = AppColors.primary,
  });

  final String label;
  final IconData? icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
              ),
              child: Icon(icon, size: 16, color: accent),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (isDark
                      ? AppTextStyles.font14White
                      : AppTextStyles.font14Black)
                  .copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Divider(
              height: 1,
              color: isDark ? Colors.white12 : Colors.black12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft info / tip banner for auth flows.
class AuthInfoBanner extends StatelessWidget {
  const AuthInfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.accent = AppColors.primary,
  });

  final String message;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: accent.withValues(alpha: isDark ? 0.12 : 0.08),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: (isDark
                      ? AppTextStyles.font14White
                      : AppTextStyles.font14Black)
                  .copyWith(
                fontSize: 13,
                height: 1.45,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero icon badge shown above the form (e.g. lock for reset password).
class AuthHeroBadge extends StatelessWidget {
  const AuthHeroBadge({
    super.key,
    required this.icon,
    this.accent = AppColors.primary,
    this.accentSecondary = AppColors.primary2,
  });

  final IconData icon;
  final Color accent;
  final Color accentSecondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent, accentSecondary],
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.38),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 34),
      ),
    );
  }
}

/// Profile photo picker for signup.
class AuthProfilePicker extends StatelessWidget {
  const AuthProfilePicker({
    super.key,
    required this.image,
    required this.onTap,
    this.accent = AppColors.primary,
    this.accentSecondary = AppColors.primary2,
    this.hint,
  });

  final File? image;
  final VoidCallback onTap;
  final Color accent;
  final Color accentSecondary;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [accent, accentSecondary],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? const Color(0xFF0B1220) : Colors.white,
                    ),
                    child: ClipOval(
                      child: image != null
                          ? Image.file(image!, fit: BoxFit.cover)
                          : Icon(
                              Icons.person_outline_rounded,
                              size: 44,
                              color: isDark ? Colors.white38 : accent,
                            ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [accent, accentSecondary],
                    ),
                    border: Border.all(
                      color: isDark ? const Color(0xFF0B1220) : Colors.white,
                      width: 2.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 10),
          Text(
            hint!,
            style: (isDark
                    ? AppTextStyles.font14White
                    : AppTextStyles.font14Black)
                .copyWith(
              fontSize: 12,
              color: isDark ? Colors.white54 : Colors.black45,
            ),
          ),
        ],
      ],
    );
  }
}

/// Polished category chip grid for signup.
class AuthCategoryChips extends StatelessWidget {
  const AuthCategoryChips({
    super.key,
    required this.selected,
    required this.onToggle,
    this.accent = AppColors.primary,
  });

  final Set<String> selected;
  final void Function(ListeningCategory category, bool isSelected) onToggle;
  final Color accent;

  static IconData _iconFor(ListeningCategory cat) {
    return switch (cat) {
      ListeningCategory.science => Icons.biotech_rounded,
      ListeningCategory.education => Icons.school_rounded,
      ListeningCategory.news => Icons.newspaper_rounded,
      ListeningCategory.health => Icons.favorite_rounded,
      ListeningCategory.business => Icons.business_center_rounded,
      ListeningCategory.arts => Icons.palette_rounded,
      ListeningCategory.music => Icons.music_note_rounded,
      ListeningCategory.podcasts => Icons.podcasts_rounded,
      ListeningCategory.spirituality => Icons.self_improvement_rounded,
      ListeningCategory.languageLearning => Icons.translate_rounded,
      ListeningCategory.selfImprovement => Icons.trending_up_rounded,
      ListeningCategory.sports => Icons.sports_soccer_rounded,
      ListeningCategory.comedy => Icons.sentiment_very_satisfied_rounded,
      ListeningCategory.fiction => Icons.auto_stories_rounded,
      ListeningCategory.government => Icons.account_balance_rounded,
      ListeningCategory.history => Icons.history_edu_rounded,
      ListeningCategory.societyAndCulture => Icons.groups_rounded,
      ListeningCategory.technology => Icons.memory_rounded,
      ListeningCategory.trueCrime => Icons.gavel_rounded,
      ListeningCategory.tvAndFilm => Icons.movie_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ListeningCategory.values.map((cat) {
        final isSelected = selected.contains(cat.name);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onToggle(cat, !isSelected),
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: isSelected
                      ? LinearGradient(
                          colors: [accent, Color.lerp(accent, Colors.black, 0.15)!],
                        )
                      : null,
                  color: isSelected
                      ? null
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.white),
                  border: Border.all(
                    color: isSelected
                        ? accent
                        : (isDark ? Colors.white24 : Colors.black12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _iconFor(cat),
                      size: 15,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.white60 : Colors.black54),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cat.displayName,
                      style: AppTextStyles.font14White.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Styled text link for secondary actions (e.g. forgot password).
class AuthTextLink extends StatelessWidget {
  const AuthTextLink({
    super.key,
    required this.label,
    required this.onTap,
    this.accent = AppColors.primary,
    this.align = AlignmentDirectional.centerEnd,
  });

  final String label;
  final VoidCallback onTap;
  final Color accent;
  final AlignmentDirectional align;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: align,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: accent,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          label,
          style: AppTextStyles.font14White.copyWith(
            color: accent,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

enum AuthLoaderStyle { dots, ring, pulse }

/// Customizable loading animation for auth buttons and inline states.
class AuthLoadingIndicator extends StatefulWidget {
  const AuthLoadingIndicator({
    super.key,
    this.color = Colors.white,
    this.size = 24,
    this.strokeWidth = 2.5,
    this.style = AuthLoaderStyle.dots,
  });

  final Color color;
  final double size;
  final double strokeWidth;
  final AuthLoaderStyle style;

  @override
  State<AuthLoadingIndicator> createState() => _AuthLoadingIndicatorState();
}

class _AuthLoadingIndicatorState extends State<AuthLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.style) {
      AuthLoaderStyle.ring => SizedBox(
          width: widget.size,
          height: widget.size,
          child: CircularProgressIndicator(
            strokeWidth: widget.strokeWidth,
            color: widget.color,
          ),
        ),
      AuthLoaderStyle.pulse => AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final scale = 0.72 + (math.sin(_controller.value * math.pi * 2) + 1) * 0.14;
            final opacity = 0.45 + (math.sin(_controller.value * math.pi * 2) + 1) * 0.275;
            return Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: opacity,
                child: child,
              ),
            );
          },
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color,
            ),
          ),
        ),
      AuthLoaderStyle.dots => AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                final phase = (_controller.value + index * 0.22) % 1.0;
                final bounce = math.sin(phase * math.pi);
                final dotSize = widget.size * 0.34;

                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: widget.size * 0.12),
                  child: Transform.translate(
                    offset: Offset(0, -bounce * widget.size * 0.22),
                    child: Container(
                      width: dotSize,
                      height: dotSize,
                      decoration: BoxDecoration(
                        color: widget.color.withValues(
                          alpha: 0.45 + bounce * 0.55,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
    };
  }
}
