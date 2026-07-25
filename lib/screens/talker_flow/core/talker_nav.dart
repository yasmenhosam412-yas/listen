import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

/// Floating talker bottom navigation — matches listener dock style.
class TalkerBottomNavBar extends StatelessWidget {
  const TalkerBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onChanged,
    required this.bottomPadding,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;
  final double bottomPadding;

  static const double barHeight = 74;
  static const double horizontalInset = 14;
  static const double bottomInset = 10;

  static double clearance(double bottomPadding) =>
      barHeight + bottomInset + bottomPadding + 8;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1A1F26) : Colors.white;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE2E8F0);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.45)
        : AppColors.primary2.withValues(alpha: 0.18);
    final muted = isDark ? const Color(0xFF9AA6B2) : const Color(0xFF64748B);

    final items = <_TalkerNavSpec>[
      _TalkerNavSpec(
        icon: Icons.add_circle_outline_rounded,
        activeIcon: Icons.add_circle_rounded,
        label: AppTexts.publish,
      ),
      _TalkerNavSpec(
        icon: Icons.lightbulb_outline_rounded,
        activeIcon: Icons.lightbulb_rounded,
        label: AppTexts.inspiration,
      ),
      _TalkerNavSpec(
        icon: Icons.podcasts_outlined,
        activeIcon: Icons.podcasts_rounded,
        label: AppTexts.podcastsE,
      ),
      _TalkerNavSpec(
        icon: Icons.bar_chart_outlined,
        activeIcon: Icons.bar_chart_rounded,
        label: AppTexts.statics,
      ),
    ];

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalInset,
          0,
          horizontalInset,
          bottomInset + bottomPadding,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SizedBox(
            height: barHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _TalkerNavDestination(
                        spec: items[i],
                        selected: currentIndex == i,
                        mutedColor: muted,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onChanged(i);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TalkerNavSpec {
  const _TalkerNavSpec({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _TalkerNavDestination extends StatelessWidget {
  const _TalkerNavDestination({
    required this.spec,
    required this.selected,
    required this.mutedColor,
    required this.onTap,
  });

  final _TalkerNavSpec spec;
  final bool selected;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: selected
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  )
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? spec.activeIcon : spec.icon,
                size: 22,
                color: selected ? Colors.white : mutedColor,
              ),
              const SizedBox(height: 4),
              Text(
                spec.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? Colors.white : mutedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
