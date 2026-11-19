import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/widgets/cartoon_coach_avatar.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';

/// Compact coach prompt shown above the reflection / note editor.
class CoachReflectionBanner extends StatelessWidget {
  const CoachReflectionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachCubit, CoachState>(
      builder: (context, state) {
        if (!state.hasCoach) return const SizedBox.shrink();
        final coach = state.character;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: coach.secondary.withValues(alpha: 0.55),
            border: Border.all(color: coach.primary.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              CartoonCoachAvatar(character: coach, size: 56),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.displayName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: PlayerTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppTexts.coachReflectionPrompt,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: PlayerTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
