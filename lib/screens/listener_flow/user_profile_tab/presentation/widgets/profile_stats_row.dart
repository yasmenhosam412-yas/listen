import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../controllers/profile_state.dart';

class ProfileStatsRow extends StatelessWidget {
  final ProfileState state;
  final VoidCallback onFavouritesTap;
  final VoidCallback onInProgressTap;
  final VoidCallback onCompletedTap;

  const ProfileStatsRow({
    super.key,
    required this.state,
    required this.onFavouritesTap,
    required this.onInProgressTap,
    required this.onCompletedTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatTile(
              label: AppTexts.favourites,
              value: context.watch<FavBloc>().state.favListUUIDS.length.toString(),
              icon: Icons.favorite_rounded,
              color: const Color(0xFFE53935),
              onTap: onFavouritesTap,
            ),
          ),
          _divider(),
          Expanded(
            child: _StatTile(
              label: AppTexts.inProgress,
              value: (state.userProgressModel?.length ?? 0).toString(),
              icon: Icons.play_circle_fill_rounded,
              color: AppColors.primary2,
              onTap: onInProgressTap,
            ),
          ),
          _divider(),
          Expanded(
            child: _StatTile(
              label: AppTexts.completed,
              value: (state.userCompltedModel?.length ?? 0).toString(),
              icon: Icons.check_circle_rounded,
              color: const Color(0xFF2E7D32),
              onTap: onCompletedTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 40,
      color: HomePageTheme.hairline,
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
