import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';

/// Shared immersive chrome for login / signup / forgot-password.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.accent = AppColors.primary,
    this.accentSecondary = AppColors.primary2,
    this.onBack,
    this.footer,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Color accent;
  final Color accentSecondary;
  final VoidCallback? onBack;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final bg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF3F7FC);

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -size.height * 0.08,
            right: -size.width * 0.2,
            child: _GlowOrb(
              size: size.width * 0.7,
              color: accent.withValues(alpha: isDark ? 0.22 : 0.18),
            ),
          ),
          Positioned(
            bottom: size.height * 0.15,
            left: -size.width * 0.25,
            child: _GlowOrb(
              size: size.width * 0.55,
              color: accentSecondary.withValues(alpha: isDark ? 0.16 : 0.12),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppPadding.medium,
                    AppPadding.small,
                    AppPadding.medium,
                    0,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: onBack == null
                            ? null
                            : IconButton(
                                onPressed: onBack,
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                      ),
                      const Spacer(),
                      _BrandMark(
                        accent: accent,
                        accentSecondary: accentSecondary,
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppPadding.large,
                      AppPadding.medium,
                      AppPadding.large,
                      AppPadding.large,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: (isDark
                                  ? AppTextStyles.font16White
                                  : AppTextStyles.font16Black)
                              .copyWith(
                                fontSize: 28,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: (isDark
                                  ? AppTextStyles.font14White
                                  : AppTextStyles.font14Black)
                              .copyWith(
                                fontSize: 14,
                                height: 1.45,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.black54,
                              ),
                        ),
                        const SizedBox(height: AppPadding.xlarge),
                        child,
                        if (footer != null) ...[
                          const SizedBox(height: AppPadding.large),
                          footer!,
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AuthGradientButton extends StatelessWidget {
  const AuthGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.accent = AppColors.primary,
    this.accentSecondary = AppColors.primary2,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color accent;
  final Color accentSecondary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: enabled
                    ? [accent, accentSecondary]
                    : [
                        accent.withValues(alpha: 0.45),
                        accentSecondary.withValues(alpha: 0.45),
                      ],
              ),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.font14White.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;

    return SizedBox(
      height: 54,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: isDark
                  ? Colors.white.withValues(alpha: enabled ? 0.08 : 0.04)
                  : Colors.white.withValues(alpha: enabled ? 0.95 : 0.55),
              border: Border.all(
                color: isDark ? Colors.white24 : Colors.black12,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'G',
                  style: AppTextStyles.font16White.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF4285F4),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: AppTextStyles.font14White.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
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

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? Colors.white24 : Colors.black12;
    final textColor = isDark ? Colors.white54 : Colors.black45;

    return Row(
      children: [
        Expanded(child: Divider(color: line)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: AppTextStyles.font14White.copyWith(
              fontSize: 12,
              color: textColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: Divider(color: line)),
      ],
    );
  }
}

class AuthLinkRow extends StatelessWidget {
  const AuthLinkRow({
    super.key,
    required this.prompt,
    required this.actionLabel,
    required this.onTap,
    this.accent = AppColors.primary,
  });

  final String prompt;
  final String actionLabel;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            style: (isDark
                    ? AppTextStyles.font14White
                    : AppTextStyles.font14Black)
                .copyWith(color: isDark ? Colors.white70 : Colors.black54),
            children: [
              TextSpan(text: prompt),
              TextSpan(
                text: ' $actionLabel',
                style: AppTextStyles.font14White.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({
    required this.accent,
    required this.accentSecondary,
  });

  final Color accent;
  final Color accentSecondary;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, accentSecondary],
            ),
          ),
          child: const Icon(
            Icons.headphones_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          AppTexts.appNameShort,
          style: AppTextStyles.font16White.copyWith(
            fontSize: 16,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
