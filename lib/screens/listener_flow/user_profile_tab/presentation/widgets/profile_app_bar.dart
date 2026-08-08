import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import '../../../../../core/routes/routes.dart';
import '../controllers/profile_state.dart';
import 'profile_stats_row.dart';

class ProfileAppBar extends StatelessWidget {
  final ProfileState state;
  final VoidCallback onRefresh;
  final VoidCallback onFavouritesTap;
  final VoidCallback onInProgressTap;
  final VoidCallback onCompletedTap;

  const ProfileAppBar({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onFavouritesTap,
    required this.onInProgressTap,
    required this.onCompletedTap,
  });

  @override
  Widget build(BuildContext context) {
    final profile = state.userModel!;

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.username,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                          letterSpacing: -0.6,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.email,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: HomePageTheme.inkPrimary.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                _HeaderIconButton(
                  icon: Icons.translate_rounded,
                  onPressed: () => context.setLocale(
                    context.locale.languageCode == 'ar'
                        ? const Locale('en')
                        : const Locale('ar'),
                  ),
                ),
                const SizedBox(width: 8),
                _HeaderIconButton(
                  icon: Icons.settings_rounded,
                  onPressed: () async {
                    await context.pushNamed(
                      Routes.settings,
                      extra: state.userModel,
                    );
                    if (!context.mounted) return;
                    onRefresh();
                    final uid = FirebaseAuth.instance.currentUser?.uid;
                    if (uid != null) {
                      context.read<HomeBloc>().add(
                        GetProfileCategoriesEvent(uid: uid),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                color: HomePageTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: HomePageTheme.hairline),
                boxShadow: HomePageTheme.cardShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary2.withValues(alpha: 0.2),
                              width: 3,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: const Color(0xFFE8F0F8),
                            backgroundImage: profile.image.isNotEmpty
                                ? CachedNetworkImageProvider(profile.image)
                                : null,
                            child: profile.image.isEmpty
                                ? const Icon(
                                    Icons.person_rounded,
                                    size: 44,
                                    color: AppColors.primary2,
                                  )
                                : null,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.amber, AppColors.amberTwo],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ProfileStatsRow(
                      state: state,
                      onFavouritesTap: onFavouritesTap,
                      onInProgressTap: onInProgressTap,
                      onCompletedTap: onCompletedTap,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: Icon(icon, color: AppColors.primary2, size: 22),
        ),
      ),
    );
  }
}
