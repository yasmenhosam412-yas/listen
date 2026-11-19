import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PremiumProfileCard extends StatelessWidget {
  const PremiumProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PremiumCubit, PremiumState>(
      builder: (context, state) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => PremiumAccess.openPaywall(context),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.amber.withValues(alpha: 0.22),
                    HomePageTheme.surface,
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border:
                    Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
                boxShadow: HomePageTheme.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.amberTwo,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.isPremium
                              ? AppTexts.premiumActiveTitle
                              : AppTexts.premiumTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          state.isPremium
                              ? AppTexts.premiumActiveSubtitle
                              : AppTexts.premiumCardSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: HomePageTheme.inkPrimary
                                .withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: HomePageTheme.inkMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
