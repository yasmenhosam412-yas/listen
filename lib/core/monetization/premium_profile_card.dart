import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_paywall_screen.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PremiumProfileCard extends StatelessWidget {
  const PremiumProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PremiumCubit, PremiumState>(
      builder: (context, state) {
        return Container(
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
            border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      state.isPremium
                          ? Icons.workspace_premium_rounded
                          : Icons.auto_awesome_rounded,
                      color: AppColors.amberTwo,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.isPremium
                          ? AppTexts.premiumActiveTitle
                          : AppTexts.premiumTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                state.isPremium
                    ? (state.cancelsAtPeriodEnd && state.expiresAt != null
                        ? AppTexts.premiumCancelEnds(
                            DateFormat.yMMMd().format(state.expiresAt!),
                          )
                        : AppTexts.premiumActiveSubtitle)
                    : AppTexts.premiumCardSubtitle,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.65),
                ),
              ),
              if (!state.isPremium) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    AppTexts.premiumPerkAds,
                    AppTexts.premiumPerkReciters,
                    AppTexts.premiumPerkOffline,
                    AppTexts.premiumPerkStudio,
                    AppTexts.premiumPerkTimer,
                    AppTexts.premiumPerkSpeed,
                  ].map((label) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: HomePageTheme.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amberTwo,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  AppTexts.premiumFromPrice(MonetizationConfig.monthlyPriceEgp),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amberTwo,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.push(Routes.premium),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amberTwo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    state.isPremium
                        ? AppTexts.premiumManage
                        : AppTexts.premiumCta,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              if (state.isPremium && state.canCancelInApp) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: state.purchasePending
                        ? null
                        : () async {
                            final cubit = context.read<PremiumCubit>();
                            final cancelled =
                                await cancelPremiumSubscription(context);
                            if (!context.mounted) return;
                            if (cancelled) {
                              Toasts.displayToast(
                                cubit.state.expiresAt != null
                                    ? AppTexts.premiumCancelledUntil(
                                        DateFormat.yMMMd().format(
                                          cubit.state.expiresAt!,
                                        ),
                                      )
                                    : AppTexts.premiumCancelled,
                              );
                              return;
                            }
                            final error = cubit.state.error;
                            if (error != null && error.isNotEmpty) {
                              Toasts.displayToast(AppTexts.premiumCancelFailed);
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: state.purchasePending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.redAccent,
                            ),
                          )
                        : Text(
                            AppTexts.premiumCancel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
