import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Shared editorial chrome for the talker flow.
class TalkerPageHeader extends StatelessWidget {
  const TalkerPageHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.leading,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 8),
            ],
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: HomePageTheme.surfaceMuted,
                borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
              ),
              child: Icon(icon, color: HomePageTheme.inkPrimary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.15,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

class TalkerIconButton extends StatelessWidget {
  const TalkerIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? HomePageTheme.inkPrimary;
    final button = Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Material(
        color: HomePageTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: iconColor, size: 20),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class TalkerQuotaBanner extends StatelessWidget {
  const TalkerQuotaBanner({
    super.key,
    required this.label,
    this.onTap,
    this.padded = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final dark = HomePageTheme.isDark;
    return Padding(
      padding: padded
          ? const EdgeInsets.fromLTRB(16, 0, 16, 12)
          : EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              color: dark
                  ? const Color(0xFFE89A2D).withValues(alpha: 0.16)
                  : const Color(0xFFFFF4E0),
              borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
              border: Border.all(
                color: const Color(0xFFE89A2D).withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 18,
                  color: Color(0xFFE89A2D),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: dark
                          ? const Color(0xFFFFD78A)
                          : const Color(0xFF8A5A12),
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: const Color(0xFFE89A2D).withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TalkerInkButton extends StatelessWidget {
  const TalkerInkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.enabled = true,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool enabled;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final bg = !enabled
        ? HomePageTheme.surfaceMuted
        : destructive
            ? const Color(0xFFC44536)
            : HomePageTheme.inkPrimary;
    final fg = !enabled ? HomePageTheme.inkMuted : HomePageTheme.canvas;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
        child: Ink(
          height: 52,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: fg, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CreatorModeBar extends StatelessWidget {
  const CreatorModeBar({
    super.key,
    required this.writerMode,
    required this.onChanged,
  });

  final bool writerMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: HomePageTheme.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              Expanded(
                child: _CreatorModeChip(
                  label: AppTexts.creatorTalker,
                  icon: Icons.mic_rounded,
                  selected: !writerMode,
                  onTap: () => onChanged(false),
                ),
              ),
              Expanded(
                child: _CreatorModeChip(
                  label: AppTexts.creatorWriter,
                  icon: Icons.menu_book_rounded,
                  selected: writerMode,
                  onTap: () => onChanged(true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatorModeChip extends StatelessWidget {
  const _CreatorModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? HomePageTheme.inkPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color:
                      selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
