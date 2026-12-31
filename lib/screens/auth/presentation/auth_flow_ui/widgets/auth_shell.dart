import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_form_widgets.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Shared immersive chrome for login / signup / forgot-password.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.accent = AppColors.primary,
    this.accentSecondary = AppColors.primary2,
    this.heroIcon,
    this.onBack,
    this.footer,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Color accent;
  final Color accentSecondary;
  final IconData? heroIcon;
  final VoidCallback? onBack;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final bg = isDark ? const Color(0xFF071018) : const Color(0xFFF4F6FA);

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -size.height * 0.06,
            right: -size.width * 0.18,
            child: _GlowOrb(
              size: size.width * 0.75,
              color: accent.withValues(alpha: isDark ? 0.26 : 0.14),
            ),
          ),
          Positioned(
            bottom: size.height * 0.12,
            left: -size.width * 0.22,
            child: _GlowOrb(
              size: size.width * 0.58,
              color: accentSecondary.withValues(alpha: isDark ? 0.14 : 0.10),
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
                        width: 44,
                        height: 44,
                        child: onBack == null
                            ? null
                            : _GlassIconButton(
                                icon: Icons.arrow_back_rounded,
                                onPressed: onBack!,
                                isDark: isDark,
                              ),
                      ),
                      const Spacer(),
                      _BrandMark(
                        accent: accent,
                        accentSecondary: accentSecondary,
                      ),
                      const Spacer(),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppPadding.large,
                      AppPadding.medium,
                      AppPadding.large,
                      AppPadding.large,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (heroIcon != null) ...[
                          _HeroIconBadge(
                            icon: heroIcon!,
                            accent: accent,
                            accentSecondary: accentSecondary,
                          ),
                          const SizedBox(height: AppPadding.large),
                        ],
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: isDark
                                ? [
                                    Colors.white,
                                    Colors.white.withValues(alpha: 0.85),
                                  ]
                                : [Colors.black87, Colors.black54],
                          ).createShader(bounds),
                          child: Text(
                            title,
                            style:
                                (isDark
                                        ? AppTextStyles.font16White
                                        : AppTextStyles.font16Black)
                                    .copyWith(
                                      fontSize: 30,
                                      height: 1.15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          subtitle,
                          style:
                              (isDark
                                      ? AppTextStyles.font14White
                                      : AppTextStyles.font14Black)
                                  .copyWith(
                                    fontSize: 15,
                                    height: 1.5,
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.65)
                                        : Colors.black.withValues(alpha: 0.50),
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
    this.icon,
    this.isLoading = false,
    this.loaderStyle = AuthLoaderStyle.dots,
    this.loaderSize = 22,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color accent;
  final Color accentSecondary;
  final IconData? icon;
  final bool isLoading;
  final AuthLoaderStyle loaderStyle;
  final double loaderSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: enabled || isLoading
                    ? [accent, Color.lerp(accent, Colors.black, 0.15)!]
                    : [
                        accent.withValues(alpha: 0.45),
                        accentSecondary.withValues(alpha: 0.45),
                      ],
              ),
              boxShadow: enabled || isLoading
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.38),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: isLoading
                  ? AuthLoadingIndicator(
                      color: Colors.white,
                      size: loaderSize,
                      style: loaderStyle,
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: AppTextStyles.font14White.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                        if (icon != null) ...[
                          const SizedBox(width: 8),
                          Icon(icon, color: Colors.white, size: 20),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthAppleButton extends StatelessWidget {
  const AuthAppleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null && !isLoading;

    return SizedBox(
      height: 56,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SignInWithAppleButton(
            onPressed: enabled ? onPressed : null,
            text: label,
            height: 56,
            style: isDark
                ? SignInWithAppleButtonStyle.white
                : SignInWithAppleButtonStyle.black,
            borderRadius: BorderRadius.circular(18),
          ),
          if (isLoading)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: (isDark ? Colors.white : Colors.black).withValues(
                    alpha: 0.55,
                  ),
                ),
                child: Center(
                  child: AuthLoadingIndicator(
                    color: isDark ? Colors.black : Colors.white,
                    size: 22,
                    style: AuthLoaderStyle.ring,
                  ),
                ),
              ),
            ),
        ],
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
      height: 56,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: isDark
                  ? Colors.white.withValues(alpha: enabled ? 0.07 : 0.03)
                  : Colors.white,
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.black.withValues(alpha: 0.08),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _GoogleGlyph(),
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

class _GoogleGlyph extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);

    final blue = Paint()..color = const Color(0xFF4285F4);
    final green = Paint()..color = const Color(0xFF34A853);
    final yellow = Paint()..color = const Color(0xFFFBBC05);
    final red = Paint()..color = const Color(0xFFEA4335);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -0.4,
      2.2,
      true,
      blue,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      1.8,
      1.2,
      true,
      green,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      3.0,
      1.4,
      true,
      yellow,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      4.4,
      1.6,
      true,
      red,
    );

    canvas.drawCircle(center, r * 0.58, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? Colors.white24 : Colors.black12;
    final textColor = isDark ? Colors.white54 : Colors.black38;

    return Row(
      children: [
        Expanded(child: Divider(color: line, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label,
            style: AppTextStyles.font14White.copyWith(
              fontSize: 12,
              color: textColor,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Expanded(child: Divider(color: line, thickness: 1)),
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            style:
                (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black)
                    .copyWith(
                      fontSize: 14,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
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
  const _BrandMark({required this.accent, required this.accentSecondary});

  final Color accent;
  final Color accentSecondary;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, accentSecondary],
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.32),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          AppTexts.appNameShort,
          style: AppTextStyles.font16White.copyWith(
            fontSize: 16,
            letterSpacing: 0.6,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }
}

class _HeroIconBadge extends StatelessWidget {
  const _HeroIconBadge({
    required this.icon,
    required this.accent,
    required this.accentSecondary,
  });

  final IconData icon;
  final Color accent;
  final Color accentSecondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [accent, accentSecondary]),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 32),
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.onPressed,
    required this.isDark,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.85),
            border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
          ),
          child: Icon(
            icon,
            color: isDark ? Colors.white : Colors.black87,
            size: 22,
          ),
        ),
      ),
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
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
