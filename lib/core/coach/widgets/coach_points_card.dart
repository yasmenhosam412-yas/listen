import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/coach_points_store.dart';
import 'package:liste/core/coach/widgets/cartoon_coach_avatar.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/section_header.dart';

class CoachPointsCard extends StatelessWidget {
  const CoachPointsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachCubit, CoachState>(
      builder: (context, state) {
        if (!state.loaded) return const SizedBox.shrink();
        final coach = state.character;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: AppTexts.coachPointsTitle),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [
                    coach.secondary.withValues(
                      alpha: HomePageTheme.isDark ? 0.35 : 0.95,
                    ),
                    coach.primary.withValues(alpha: 0.22),
                  ],
                ),
                border: Border.all(color: coach.primary.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  CartoonCoachAvatar(character: coach, size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTexts.coachPointsTotal(state.points),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppTexts.coachPointsHowTo(
                            CoachPointsStore.listenPoints,
                            CoachPointsStore.reflectionPoints,
                            CoachPointsStore.playlistPoints,
                            CoachPointsStore.challengePoints,
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
