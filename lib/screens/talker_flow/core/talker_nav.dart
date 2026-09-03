import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Floating talker bottom navigation — matches listener dock style.
class TalkerBottomNavBar extends StatelessWidget {
  const TalkerBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onChanged,
    required this.bottomPadding,
    this.writerMode = false,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;
  final double bottomPadding;
  final bool writerMode;

  static const double barHeight = 70;
  static const double horizontalInset = 16;
  static const double bottomInset = 12;

  static double clearance(double bottomPadding) =>
      barHeight + bottomInset + bottomPadding + 8;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    HomePageTheme.isDark = isDark;

    final items = writerMode
        ? <_TalkerNavSpec>[
            _TalkerNavSpec(
              icon: Icons.edit_note_outlined,
              activeIcon: Icons.edit_note_rounded,
              label: AppTexts.writerStudio,
            ),
            _TalkerNavSpec(
              icon: Icons.bar_chart_outlined,
              activeIcon: Icons.bar_chart_rounded,
              label: AppTexts.statics,
            ),
          ]
        : <_TalkerNavSpec>[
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
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.10),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SizedBox(
            height: barHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _TalkerNavDestination(
                        spec: items[i],
                        selected: currentIndex == i,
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
    required this.onTap,
  });

  final _TalkerNavSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selectedFill = HomePageTheme.inkPrimary;
    final selectedFg = HomePageTheme.canvas;
    final muted = HomePageTheme.inkMuted;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? selectedFill : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? spec.activeIcon : spec.icon,
                size: 22,
                color: selected ? selectedFg : muted,
              ),
              const SizedBox(height: 3),
              Text(
                spec.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? selectedFg : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
