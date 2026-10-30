import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/widgets/home_upgrade_alert.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';

import '../auth/presentation/controller/auth_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _pulse;
  late final AnimationController _wave;

  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  late final Animation<Offset> _rise;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFF4F0E8),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _fadeIn = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
    _scaleIn = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(parent: _enter, curve: Curves.easeOutBack),
    );
    _rise = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic));

    _enter.forward();
    unawaited(AppUpgrader.ensureInitialized());
    _checkAuth();
  }

  void _checkAuth() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.read<AuthBloc>().add(FetchUserTypeEvent(user.uid));
    } else {
      context.read<AuthBloc>().add(UserAutoLoginEvent());
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _pulse.dispose();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.requestState == RequestState.loaded) {
            context.read<CoachCubit>().hydrate(state.userModel.coachId);
            unawaited(context.read<CoachCubit>().syncFromRemote());
            if (state.userType == UserType.listener.name) {
              final cats = state.categories.isNotEmpty
                  ? state.categories
                  : state.userModel.listeningCategories;
              context.go(Routes.listenerHome, extra: cats);
            } else if (isCreatorUserType(state.userType)) {
              final cats = state.categories.isNotEmpty
                  ? state.categories
                  : state.userModel.listeningCategories;
              context.go(Routes.talkerHome, extra: cats);
            } else {
              context.go(Routes.login);
            }
          } else if (state.requestState == RequestState.error) {
            context.go(Routes.login);
          }
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const _SplashBackdrop(),
              SafeArea(
                child: FadeTransition(
                  opacity: _fadeIn,
                  child: SlideTransition(
                    position: _rise,
                    child: ScaleTransition(
                      scale: _scaleIn,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          children: [
                            const Spacer(flex: 3),
                            _BrandMark(pulse: _pulse),
                            const SizedBox(height: 28),
                            Text(
                              AppTexts.appNameShort,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                letterSpacing:
                                    context.locale.languageCode == 'ar'
                                        ? 0
                                        : -1.2,
                                height: 1.05,
                                color: const Color(0xFF1A1714),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppTexts.pleaseWait,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                                color: Color(0xFF7A7268),
                              ),
                            ),
                            const Spacer(flex: 4),
                            _SplashProgress(wave: _wave),
                            const SizedBox(height: 36),
                          ],
                        ),
                      ),
                    ),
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

class _SplashBackdrop extends StatelessWidget {
  const _SplashBackdrop();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: Color(0xFFF4F0E8)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: _GlowOrb(
              size: 240,
              color: Color(0x333E9BE8),
            ),
          ),
          Positioned(
            bottom: -40,
            left: -80,
            child: _GlowOrb(
              size: 260,
              color: Color(0x33FFBF66),
            ),
          ),
        ],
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.pulse});

  final AnimationController pulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final breathe = 1 + (pulse.value * 0.025);
        return Transform.scale(scale: breathe, child: child);
      },
      child: Container(
        width: 176,
        height: 176,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF6),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: const Color(0xFFE6DFD4)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 28,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Image.asset(
          AppImages.noImage,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _SplashProgress extends StatelessWidget {
  const _SplashProgress({required this.wave});

  final AnimationController wave;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: wave,
      builder: (context, _) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 5; i++)
                  Container(
                    width: 5,
                    height: 8 +
                        (math.sin((wave.value * math.pi * 2) + i * 0.9).abs() *
                            16),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i.isEven ? AppColors.primary2 : AppColors.amberTwo,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              AppTexts.loading,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing:
                    context.locale.languageCode == 'ar' ? 0 : 0.6,
                color: const Color(0xFF7A7268),
              ),
            ),
          ],
        );
      },
    );
  }
}
