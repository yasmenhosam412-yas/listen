import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';

class OnBoardingScreen extends StatefulWidget {
  const OnBoardingScreen({super.key});

  @override
  State<OnBoardingScreen> createState() => _OnBoardingScreenState();
}

class _OnBoardingScreenState extends State<OnBoardingScreen>
    with TickerProviderStateMixin {
  final PageController _controller = PageController();
  int _currentPage = 0;
  late final AnimationController _contentController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  List<_OnboardSlide> get _slides => [
        _OnboardSlide(
          title: AppTexts.onboarding,
          description: AppTexts.discoverPodcasts,
          image: AppImages.boarding1,
          icon: Icons.headphones_rounded,
          accent: AppColors.primary,
        ),
        _OnboardSlide(
          title: AppTexts.onboarding2,
          description: AppTexts.discoverPodcasts2,
          image: AppImages.boarding2,
          icon: Icons.mic_none_rounded,
          accent: AppColors.amber,
        ),
        _OnboardSlide(
          title: AppTexts.onboarding3,
          description: AppTexts.discoverPodcasts3,
          image: AppImages.boarding3,
          icon: Icons.cloud_download_rounded,
          accent: const Color(0xFF7B8CFF),
        ),
      ];

  bool get _isLastPage => _currentPage == _slides.length - 1;
  _OnboardSlide get _current => _slides[_currentPage];

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fadeAnim = CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _contentController, curve: Curves.easeOutCubic),
    );
    _contentController.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _goToLogin() => context.goNamed(Routes.login);

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _contentController
      ..reset()
      ..forward();
  }

  void _nextOrFinish() {
    if (_isLastPage) {
      _goToLogin();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final compact = MediaQuery.sizeOf(context).height < 740;
    final accent = _current.accent;
    final gap = compact ? AppPadding.medium : AppPadding.large;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF071018) : const Color(0xFFF4F6FA),
      body: Stack(
        children: [
          _Atmosphere(accent: accent, isDark: isDark),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppPadding.large,
              ),
              child: Column(
                children: [
                  SizedBox(height: compact ? 4 : AppPadding.small),
                  Row(
                    children: [
                      _BrandMark(isDark: isDark),
                      const Spacer(),
                      if (!_isLastPage) _SkipChip(onPressed: _goToLogin, isDark: isDark),
                    ],
                  ),
                  SizedBox(height: gap),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _slides.length,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        return _IllustrationCard(
                          slide: _slides[index],
                          isActive: index == _currentPage,
                        );
                      },
                    ),
                  ),
                  SizedBox(height: gap),
                  FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: _CopyBlock(
                        slide: _current,
                        index: _currentPage,
                        total: _slides.length,
                        isDark: isDark,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? AppPadding.medium : AppPadding.xlarge),
                  _StepDots(
                    count: _slides.length,
                    current: _currentPage,
                    accent: accent,
                    isDark: isDark,
                  ),
                  SizedBox(height: gap),
                  _PrimaryCta(
                    label: _isLastPage ? AppTexts.getStarted : AppTexts.next,
                    accent: accent,
                    onPressed: _nextOrFinish,
                  ),
                  SizedBox(
                    height: bottomInset > 0
                        ? AppPadding.medium
                        : AppPadding.large,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardSlide {
  const _OnboardSlide({
    required this.title,
    required this.description,
    required this.image,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String description;
  final String image;
  final IconData icon;
  final Color accent;
}

class _Atmosphere extends StatelessWidget {
  const _Atmosphere({required this.accent, required this.isDark});

  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return IgnorePointer(
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            top: -size.height * 0.08,
            right: -size.width * 0.18,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 420),
              width: size.width * 0.78,
              height: size.width * 0.78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: isDark ? 0.28 : 0.16),
                    accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: size.height * 0.18,
            left: -size.width * 0.22,
            child: Container(
              width: size.width * 0.55,
              height: size.width * 0.55,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.amber.withValues(alpha: isDark ? 0.12 : 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.primary2],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          AppTexts.appNameShort,
          style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black).copyWith(
            fontSize: 18,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SkipChip extends StatelessWidget {
  const _SkipChip({required this.onPressed, required this.isDark});

  final VoidCallback onPressed;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(99),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.05),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.10),
            ),
          ),
          child: Text(
            AppTexts.skip,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
              color: isDark ? Colors.white70 : Colors.black54,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _IllustrationCard extends StatefulWidget {
  const _IllustrationCard({
    required this.slide,
    required this.isActive,
  });

  final _OnboardSlide slide;
  final bool isActive;

  @override
  State<_IllustrationCard> createState() => _IllustrationCardState();
}

class _IllustrationCardState extends State<_IllustrationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    if (widget.isActive) {
      _scaleController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _IllustrationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _scaleController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: widget.slide.accent.withValues(alpha: 0.28),
              blurRadius: 32,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: _scaleController,
                builder: (context, child) {
                  final scale = 1.0 + (_scaleController.value * 0.07);
                  return Transform.scale(
                    scale: scale,
                    alignment: Alignment.center,
                    child: child,
                  );
                },
                child: Image.asset(
                  widget.slide.image,
                  fit: BoxFit.cover,
                ),
              ),
              Builder(builder: (context) {
                final dark = Theme.of(context).brightness == Brightness.dark;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: dark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.black.withValues(alpha: 0.08),
                      width: 1.4,
                    ),
                    borderRadius: BorderRadius.circular(32),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: dark ? 0.08 : 0.02),
                        Colors.transparent,
                        Colors.black.withValues(alpha: dark ? 0.38 : 0.18),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                );
              }),
              Builder(builder: (context) {
                final dark = Theme.of(context).brightness == Brightness.dark;
                return PositionedDirectional(
                start: 16,
                bottom: 16,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: dark
                        ? Colors.black.withValues(alpha: 0.42)
                        : Colors.white.withValues(alpha: 0.82),
                    border: Border.all(
                      color: dark
                          ? Colors.white.withValues(alpha: 0.16)
                          : Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Icon(
                    widget.slide.icon,
                    color: widget.slide.accent,
                    size: 24,
                  ),
                ),
              );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _CopyBlock extends StatelessWidget {
  const _CopyBlock({
    required this.slide,
    required this.index,
    required this.total,
    required this.isDark,
  });

  final _OnboardSlide slide;
  final int index;
  final int total;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final step = '${(index + 1).toString().padLeft(2, '0')} / '
        '${total.toString().padLeft(2, '0')}';

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: slide.accent.withValues(alpha: 0.14),
            border: Border.all(color: slide.accent.withValues(alpha: 0.35)),
          ),
          child: Text(
            step,
            style: AppTextStyles.font14White.copyWith(
              color: slide.accent,
              fontSize: 11,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppPadding.medium),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: Text(
            slide.title,
            key: ValueKey('t$index'),
            textAlign: TextAlign.center,
            style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black).copyWith(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppPadding.medium),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: Text(
            slide.description,
            key: ValueKey('d$index'),
            textAlign: TextAlign.center,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.72)
                  : Colors.black.withValues(alpha: 0.55),
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({
    required this.count,
    required this.current,
    required this.accent,
    required this.isDark,
  });

  final int count;
  final int current;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final active = index == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 8,
          width: active ? 26 : 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: active
                ? accent
                : isDark
                    ? Colors.white.withValues(alpha: 0.18)
                    : Colors.black.withValues(alpha: 0.12),
          ),
        );
      }),
    );
  }
}

class _PrimaryCta extends StatelessWidget {
  const _PrimaryCta({
    required this.label,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final Color accent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [accent, Color.lerp(accent, Colors.black, 0.18)!],
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.38),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    label,
                    key: ValueKey(label),
                    style: AppTextStyles.font14White.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
