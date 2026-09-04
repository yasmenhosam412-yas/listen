import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/challenges/presentation/challenges_cubit.dart';
import 'package:liste/screens/listener_flow/challenges/presentation/challenges_page.dart';

class ProfileChallengeCard extends StatelessWidget {
  const ProfileChallengeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ChallengesCubit()..watch(),
      child: const _ProfileChallengeBody(),
    );
  }
}

class _ProfileChallengeBody extends StatelessWidget {
  const _ProfileChallengeBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChallengesCubit, ChallengesState>(
      builder: (context, state) {
        final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final live = state.live.isNotEmpty ? state.live.first : null;
        final incoming = state.incoming.length;
        String subtitle;
        if (incoming > 0) {
          subtitle = AppTexts.challengeIncomingCount(incoming);
        } else if (live != null) {
          subtitle = AppTexts.challengeScore(
            live.myScore(uid),
            live.theirScore(uid),
          );
        } else {
          subtitle = AppTexts.challengeDuelHint;
        }

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => openChallengesPage(context),
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE85D04), Color(0xFFF48C06)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE85D04).withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.sports_kabaddi_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppTexts.challengeDuel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (incoming > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$incoming',
                          style: const TextStyle(
                            color: Color(0xFFE85D04),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
