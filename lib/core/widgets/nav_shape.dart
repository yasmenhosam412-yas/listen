import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

/// Floating listener bottom navigation.
class ListenerBottomNavBar extends StatelessWidget {
  const ListenerBottomNavBar({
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

  /// Space content / mini-player should leave above the dock.
  static double clearance(double bottomPadding) =>
      barHeight + bottomInset + bottomPadding + 8;

  static const _items = <_NavSpec>[
    _NavSpec(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      labelKey: _NavLabel.home,
    ),
    _NavSpec(
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
      labelKey: _NavLabel.community,
    ),
    _NavSpec(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      labelKey: _NavLabel.quran,
    ),
    _NavSpec(
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
      labelKey: _NavLabel.favourites,
    ),
    _NavSpec(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      labelKey: _NavLabel.profile,
    ),
  ];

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
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: _NavDestination(
                        spec: _items[i],
                        selected: currentIndex == i,
                        mutedColor: muted,
                        onTap: () {
                          if (currentIndex == i) return;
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

enum _NavLabel { home, community, quran, favourites, profile }

class _NavSpec {
  const _NavSpec({
    required this.icon,
    required this.activeIcon,
    required this.labelKey,
  });

  final IconData icon;
  final IconData activeIcon;
  final _NavLabel labelKey;

  String get label {
    switch (labelKey) {
      case _NavLabel.home:
        return AppTexts.navHome;
      case _NavLabel.community:
        return AppTexts.navCommunity;
      case _NavLabel.quran:
        return AppTexts.quran;
      case _NavLabel.favourites:
        return AppTexts.favourites;
      case _NavLabel.profile:
        return AppTexts.navProfile;
    }
  }
}

class _NavDestination extends StatelessWidget {
  const _NavDestination({
    required this.spec,
    required this.selected,
    required this.mutedColor,
    required this.onTap,
  });

  final _NavSpec spec;
  final bool selected;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const active = AppColors.primary2;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: active.withValues(alpha: 0.12),
        highlightColor: active.withValues(alpha: 0.06),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: selected
                ? active.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? spec.activeIcon : spec.icon,
                size: selected ? 24 : 22,
                color: selected ? active : mutedColor,
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? active : mutedColor,
                ),
                child: Text(
                  spec.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Legacy painter kept for any remaining references.
class SmallBNBPainter extends CustomPainter {
  final Color color;

  SmallBNBPainter({super.repaint, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    path.moveTo(0, 30);
    path.quadraticBezierTo(size.width * 0.20, 0, size.width * 0.35, 0);
    path.quadraticBezierTo(size.width * 0.50, 0, size.width * 0.65, 0);
    path.quadraticBezierTo(size.width * 0.80, 0, size.width, 30);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.3), 4, true);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
