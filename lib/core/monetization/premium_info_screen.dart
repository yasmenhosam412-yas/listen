import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

enum _Plan { monthly, yearly }

class PremiumInfoScreen extends StatefulWidget {
  const PremiumInfoScreen({super.key});

  @override
  State<PremiumInfoScreen> createState() => _PremiumInfoScreenState();
}

class _PremiumInfoScreenState extends State<PremiumInfoScreen> {
  _Plan _plan = _Plan.yearly;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: BlocBuilder<PremiumCubit, PremiumState>(
          builder: (context, state) {
            int? used;
            try {
              used = context.watch<OfflineLibraryCubit>().state.slotCount;
            } catch (_) {
              used = null;
            }
            final max = MonetizationConfig.freeOfflineDownloadLimit;

            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        backgroundColor: HomePageTheme.canvas,
                        foregroundColor: HomePageTheme.inkPrimary,
                        elevation: 0,
                        title: Text(
                          AppTexts.premiumTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _HeroCard(
                              isPremium: state.isPremium,
                              quotaLabel: !state.isPremium && used != null
                                  ? AppTexts.offlineFreeQuota(
                                      used.clamp(0, max),
                                      max,
                                    )
                                  : null,
                            ),
                            if (!state.isPremium) ...[
                              const SizedBox(height: 20),
                              Text(
                                AppTexts.premiumChoosePlan,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: HomePageTheme.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _PlanCard(
                                      title: AppTexts.premiumMonthly,
                                      price: AppTexts.premiumPriceMonthly,
                                      selected: _plan == _Plan.monthly,
                                      onTap: () => setState(
                                        () => _plan = _Plan.monthly,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _PlanCard(
                                      title: AppTexts.premiumYearly,
                                      price: AppTexts.premiumPriceYearly,
                                      badge: AppTexts.premiumBestValue,
                                      selected: _plan == _Plan.yearly,
                                      onTap: () => setState(
                                        () => _plan = _Plan.yearly,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppTexts.premiumDailyPrice(
                                  _plan == _Plan.yearly ? 2 : 5,
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: HomePageTheme.inkMuted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            Text(
                              AppTexts.premiumCoreIncluded,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: HomePageTheme.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _BenefitTile(
                              icon: Icons.download_for_offline_rounded,
                              title: AppTexts.premiumBenefitDownloads,
                              detail: AppTexts.premiumBenefitDownloadsDetail,
                            ),
                            _BenefitTile(
                              icon: Icons.tune_rounded,
                              title: AppTexts.premiumBenefitListening,
                              detail: AppTexts.premiumBenefitListeningDetail,
                            ),
                            _BenefitTile(
                              icon: Icons.flag_rounded,
                              title: AppTexts.premiumBenefitContinue,
                              detail: AppTexts.premiumBenefitContinueDetail,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppTexts.premiumTrialNote,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: HomePageTheme.inkMuted,
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                _BottomCta(
                  isPremium: state.isPremium,
                  planLabel: _plan == _Plan.yearly
                      ? AppTexts.premiumYearly
                      : AppTexts.premiumMonthly,
                  onSubscribe: () async {
                    await context.read<PremiumCubit>().activatePremium();
                    if (context.mounted) Navigator.of(context).maybePop();
                  },
                  onClose: () => Navigator.of(context).maybePop(),
                  onClear: () async {
                    await context.read<PremiumCubit>().clearPremium();
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.isPremium, this.quotaLabel});

  final bool isPremium;
  final String? quotaLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.amber.withValues(alpha: 0.32),
            HomePageTheme.surface,
            AppColors.primary.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.45)),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.amber.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.amberTwo,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isPremium ? AppTexts.premiumActiveTitle : AppTexts.premiumTitle,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPremium
                ? AppTexts.premiumActiveSubtitle
                : AppTexts.premiumSubtitle,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: HomePageTheme.inkPrimary.withValues(alpha: 0.72),
            ),
          ),
          if (quotaLabel != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                quotaLabel!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.amberTwo,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String price;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.amber.withValues(alpha: 0.18)
          : HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.amberTwo : HomePageTheme.hairline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 18,
                    color: selected
                        ? AppColors.amberTwo
                        : HomePageTheme.inkMuted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                price,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary2.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: HomePageTheme.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary2.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary2, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomCta extends StatelessWidget {
  const _BottomCta({
    required this.isPremium,
    required this.planLabel,
    required this.onSubscribe,
    required this.onClose,
    required this.onClear,
  });

  final bool isPremium;
  final String planLabel;
  final VoidCallback onSubscribe;
  final VoidCallback onClose;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      elevation: 8,
      shadowColor: Colors.black26,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isPremium) ...[
                FilledButton(
                  onPressed: onClose,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppColors.primary2,
                  ),
                  child: Text(AppTexts.premiumActiveTitle),
                ),
                TextButton(
                  onPressed: onClear,
                  child: Text(AppTexts.premiumManageClear),
                ),
              ] else
                FilledButton(
                  onPressed: onSubscribe,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppColors.amberTwo,
                    foregroundColor: Colors.black87,
                  ),
                  child: Text(
                    '${AppTexts.premiumCtaLocal} · $planLabel',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
