import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem(
            context,
            AppTexts.favourites,
            context.watch<FavBloc>().state.favListUUIDS.length.toString(),
            Icons.favorite_rounded,
            Colors.redAccent,
            onFavouritesTap,
          ),
          _buildVerticalDivider(),
          _buildStatItem(
            context,
            AppTexts.inProgress,
            (state.userProgressModel?.length ?? 0).toString(),
            Icons.play_circle_fill_rounded,
            Colors.blueAccent,
            onInProgressTap,
          ),
          _buildVerticalDivider(),
          _buildStatItem(
            context,
            AppTexts.completed,
            (state.userCompltedModel?.length ?? 0).toString(),
            Icons.check_circle_rounded,
            Colors.greenAccent,
            onCompletedTap,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTextStyles.font16White.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              label,
              style: AppTextStyles.font14White.copyWith(
                fontSize: 10,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 35, width: 1, color: Colors.white24);
  }
}
