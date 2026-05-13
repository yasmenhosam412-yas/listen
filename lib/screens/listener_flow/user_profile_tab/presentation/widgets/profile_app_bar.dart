import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profile = state.userModel!;
    
    return SliverAppBar(
      expandedHeight: MediaQuery.sizeOf(context).height * 0.5,
      pinned: true,
      elevation: 0,
      backgroundColor: isDark ? const Color(0xff1e1e1e) : AppColors.primary2,
      automaticallyImplyLeading: false,
      actions: [
        IconButton(
          onPressed: () => context.setLocale(
            context.locale.languageCode == "ar"
                ? const Locale("en")
                : const Locale("ar"),
          ),
          icon: const Icon(Icons.translate_rounded, color: Colors.white),
        ),
        IconButton(
          onPressed: () async {
            await context.pushNamed(Routes.settings, extra: state.userModel);
            onRefresh();
          },
          icon: const Icon(Icons.settings_rounded, color: Colors.white),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark 
                ? [const Color(0xff1e1e1e), const Color(0xff121212)]
                : [AppColors.primary2, AppColors.primary],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 56),
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? Colors.grey.shade800
                                    : Colors.white,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 60,
                              backgroundColor: isDark
                                  ? Colors.grey.shade900
                                  : Colors.white,
                              backgroundImage: profile.image.isNotEmpty
                                  ? CachedNetworkImageProvider(profile.image)
                                  : null,
                              child: profile.image.isEmpty
                                  ? const Icon(
                                      Icons.person,
                                      size: 70,
                                      color: AppColors.primary2,
                                    )
                                  : null,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.amber,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.star_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        profile.username,
                        style: AppTextStyles.font16White.copyWith(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: isDark ? Colors.white : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.email,
                        style: AppTextStyles.font14White.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ProfileStatsRow(
                        state: state,
                        onFavouritesTap: onFavouritesTap,
                        onInProgressTap: onInProgressTap,
                        onCompletedTap: onCompletedTap,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
