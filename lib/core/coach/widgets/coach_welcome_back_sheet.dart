import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_character.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/coach_welcome_back_store.dart';
import 'package:liste/core/coach/widgets/cartoon_coach_avatar.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Shows a gentle coach welcome-back sheet when the user returns after a break.
Future<bool> maybeShowCoachWelcomeBack(BuildContext context) async {
  CoachCubit? cubit;
  try {
    cubit = context.read<CoachCubit>();
  } catch (_) {
    return false;
  }
  if (!cubit.state.loaded || !cubit.state.hasCoach) return false;

  final streak = (await ListeningStreakStore().getInfo()).currentStreak;
  final msg = await CoachWelcomeBackStore().consumeIfDue(
    coachName: cubit.state.displayName,
    streak: streak,
  );
  if (msg == null || !context.mounted) return false;

  final coach = cubit.state.character;
  final coachName = cubit.state.displayName;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _CoachWelcomeBackSheet(
      coach: coach,
      coachName: coachName,
      awayHours: msg.awayHours,
      streak: streak,
    ),
  );
  return true;
}

class _CoachWelcomeBackSheet extends StatelessWidget {
  const _CoachWelcomeBackSheet({
    required this.coach,
    required this.coachName,
    required this.awayHours,
    required this.streak,
  });

  final CoachCharacter coach;
  final String coachName;
  final int awayHours;
  final int streak;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: HomePageTheme.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            CartoonCoachAvatar(character: coach, size: 88),
            const SizedBox(height: 14),
            Text(
              AppTexts.coachWelcomeBackTitle(coachName),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppTexts.coachWelcomeBackBody(
                coachName,
                awayHours,
                streak,
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: coach.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(AppTexts.coachWelcomeBackCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
