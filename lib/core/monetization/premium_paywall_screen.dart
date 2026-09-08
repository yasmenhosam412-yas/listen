import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/paymob_checkout_screen.dart';
import 'package:liste/core/monetization/paymob_service.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/store_launcher.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class PremiumPaywallScreen extends StatefulWidget {
  const PremiumPaywallScreen({super.key});

  @override
  State<PremiumPaywallScreen> createState() => _PremiumPaywallScreenState();
}

class _PremiumPaywallScreenState extends State<PremiumPaywallScreen> {
  String? _selectedId;

  void _ensureSelection() {
    _selectedId ??= MonetizationConfig.monthlyProductId;
  }

  Future<void> _buy(PremiumState state) async {
    final cubit = context.read<PremiumCubit>();
    final session = await cubit.createPaymobSession(
      productId: _selectedId ?? MonetizationConfig.monthlyProductId,
    );
    if (session == null || !mounted) return;
    final result = await Navigator.of(context).push<PaymobCheckoutResult>(
      MaterialPageRoute(
        builder: (_) => PaymobCheckoutScreen(session: session),
      ),
    );
    if (!mounted) return;
    paymobLog(
      'paywall result paid=${result?.paid} sawReturn=${result?.sawReturn} txn=${result?.transactionId} reason=${result?.reason}',
    );
    await cubit.confirmPaymobPayment(
      session,
      transactionId: result?.transactionId,
      silentIfUnpaid: result?.paid != true && result?.sawReturn != true,
    );
  }

  Future<void> _cancelSubscription() async {
    final cancelled = await cancelPremiumSubscription(context);
    if (!mounted || !cancelled) return;
    final until = context.read<PremiumCubit>().state.expiresAt;
    Toasts.displayToast(
      until != null
          ? AppTexts.premiumCancelledUntil(DateFormat.yMMMd().format(until))
          : AppTexts.premiumCancelled,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: BlocListener<PremiumCubit, PremiumState>(
          listenWhen: (prev, next) => !prev.isPremium && next.isPremium,
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            Toasts.displayToast(AppTexts.premiumWelcome);
            Navigator.of(context).maybePop();
          },
          child: BlocConsumer<PremiumCubit, PremiumState>(
          listenWhen: (prev, next) =>
              prev.error != next.error &&
              next.error != null &&
              next.error!.isNotEmpty &&
              !next.purchasePending,
          listener: (context, state) {
            Toasts.displayToast(_paymobErrorMessage(state.error));
          },
          builder: (context, state) {
            _ensureSelection();
            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverSafeArea(
                        bottom: false,
                        sliver: SliverToBoxAdapter(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: IconButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: Icon(
                                Icons.close_rounded,
                                color: HomePageTheme.inkPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        sliver: SliverList.list(
                          children: [
                            _HeroHeader(isPremium: state.isPremium),
                            const SizedBox(height: 22),
                            const _BenefitsCard(),
                            const SizedBox(height: 16),
                            const _AlwaysFreeCard(),
                            const SizedBox(height: 20),
                            if (state.isPremium)
                              _ActivePlanCard(
                                state: state,
                                onCancel: _cancelSubscription,
                              )
                            else
                              _PlanCards(
                                selectedId: _selectedId,
                                onSelected: (id) =>
                                    setState(() => _selectedId = id),
                              ),
                            const SizedBox(height: 16),
                            Text(
                              AppTexts.premiumLegal,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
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
                if (!state.isPremium)
                  _StickyCta(
                    state: state,
                    selectedId: _selectedId,
                    onBuy: () => _buy(state),
                  ),
              ],
            );
          },
        ),
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.isPremium});

  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    const inkOnGold = Color(0xFF1A1714);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFD78A),
            AppColors.amberTwo,
            Color(0xFFE89A2D),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.amberTwo.withValues(alpha: 0.38),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
            ),
            child: Icon(
              isPremium
                  ? Icons.workspace_premium_rounded
                  : Icons.auto_awesome_rounded,
              color: inkOnGold,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isPremium ? AppTexts.premiumActiveTitle : AppTexts.premiumTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: inkOnGold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPremium
                ? AppTexts.premiumActiveSubtitle
                : AppTexts.premiumSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: inkOnGold.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(
                label: AppTexts.premiumSamePrice,
                ink: inkOnGold,
              ),
              if (!isPremium)
                _HeroPill(
                  label: AppTexts.premiumDailyPrice(
                    MonetizationConfig.yearlyDailyEgp,
                  ),
                  ink: inkOnGold,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label, required this.ink});

  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (
        Icons.block_rounded,
        AppTexts.premiumBenefitAds,
        AppTexts.premiumBenefitAdsDetail,
      ),
      (
        Icons.record_voice_over_rounded,
        AppTexts.premiumBenefitReciters,
        AppTexts.premiumBenefitRecitersDetail,
      ),
      (
        Icons.download_for_offline_rounded,
        AppTexts.premiumBenefitDownloads,
        AppTexts.premiumBenefitDownloadsDetail,
      ),
      (
        Icons.timer_rounded,
        AppTexts.premiumBenefitTimer,
        AppTexts.premiumBenefitTimerDetail,
      ),
      (
        Icons.speed_rounded,
        AppTexts.premiumBenefitSpeed,
        AppTexts.premiumBenefitSpeedDetail,
      ),
      (
        Icons.mic_none_rounded,
        AppTexts.premiumBenefitCreator,
        AppTexts.premiumBenefitCreatorDetail,
      ),
      (
        Icons.workspace_premium_rounded,
        AppTexts.premiumBenefitBadge,
        AppTexts.premiumBenefitBadgeDetail,
      ),
      (
        Icons.queue_music_rounded,
        AppTexts.premiumBenefitPlaylists,
        AppTexts.premiumBenefitPlaylistsDetail,
      ),
      (
        Icons.tune_rounded,
        AppTexts.premiumBenefitMixer,
        AppTexts.premiumBenefitMixerDetail,
      ),
      (
        Icons.auto_awesome_rounded,
        AppTexts.premiumBenefitListening,
        AppTexts.premiumBenefitListeningDetail,
      ),
      (
        Icons.menu_book_rounded,
        AppTexts.premiumBenefitQuran,
        AppTexts.premiumBenefitQuranDetail,
      ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.premiumIncluded,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.$1, color: AppColors.amberTwo, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.$3,
                          style: TextStyle(
                            fontSize: 12.5,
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
      ),
    );
  }
}

class _AlwaysFreeCard extends StatelessWidget {
  const _AlwaysFreeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.premiumAlwaysFree,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppTexts.premiumAlwaysFreeDetail,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCards extends StatelessWidget {
  const _PlanCards({
    required this.selectedId,
    required this.onSelected,
  });

  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PlanTile(
          title: AppTexts.premiumMonthly,
          priceEgp: MonetizationConfig.monthlyPriceEgp,
          period: AppTexts.premiumPerMonth,
          hint: AppTexts.premiumBilledMonthly,
          featured: false,
          selected: selectedId == MonetizationConfig.monthlyProductId,
          onTap: () => onSelected(MonetizationConfig.monthlyProductId),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          title: AppTexts.premiumYearly,
          priceEgp: MonetizationConfig.yearlyPriceEgp,
          period: AppTexts.premiumPerYear,
          hint: AppTexts.premiumYearlyEquiv(
            MonetizationConfig.yearlyEquivalentMonthlyEgp,
          ),
          featured: true,
          selected: selectedId == MonetizationConfig.yearlyProductId,
          onTap: () => onSelected(MonetizationConfig.yearlyProductId),
        ),
      ],
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.title,
    required this.priceEgp,
    required this.period,
    required this.hint,
    required this.featured,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final int priceEgp;
  final String period;
  final String hint;
  final bool featured;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? AppColors.amberTwo
        : featured
            ? AppColors.amber.withValues(alpha: 0.55)
            : HomePageTheme.hairline;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.all(featured ? 18 : 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: featured
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.amber.withValues(alpha: selected ? 0.32 : 0.2),
                      HomePageTheme.surface,
                    ],
                  )
                : null,
            color: featured ? null : HomePageTheme.surface,
            border: Border.all(
              color: borderColor,
              width: selected || featured ? 2 : 1,
            ),
            boxShadow: featured ? HomePageTheme.cardShadow : null,
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.amberTwo : HomePageTheme.inkMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: featured ? 16 : 15,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                        ),
                        if (featured) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amberTwo,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              AppTexts.premiumBestValue,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                    if (featured && MonetizationConfig.yearlySavingsPercent > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          AppTexts.premiumSavePercent(
                            MonetizationConfig.yearlySavingsPercent,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.amberTwo,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppTexts.premiumPriceEgp(priceEgp),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: featured ? 18 : 16,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  Text(
                    period,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StickyCta extends StatelessWidget {
  const _StickyCta({
    required this.state,
    required this.selectedId,
    required this.onBuy,
  });

  final PremiumState state;
  final String? selectedId;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      elevation: 12,
      shadowColor: Colors.black26,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: _PurchaseButton(
            state: state,
            selectedId: selectedId,
            onPressed: onBuy,
          ),
        ),
      ),
    );
  }
}

class _PurchaseButton extends StatelessWidget {
  const _PurchaseButton({
    required this.state,
    required this.selectedId,
    required this.onPressed,
  });

  final PremiumState state;
  final String? selectedId;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final price = MonetizationConfig.priceEgpFor(
      selectedId ?? MonetizationConfig.monthlyProductId,
    );
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: state.purchasePending ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.amberTwo,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: state.purchasePending
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(
                AppTexts.premiumSubscribePrice(price),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
      ),
    );
  }
}

class _ActivePlanCard extends StatelessWidget {
  const _ActivePlanCard({
    required this.state,
    required this.onCancel,
  });

  final PremiumState state;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isYearly =
        (state.activeProductId ?? '').contains('yearly') ||
        (state.activeProductId ?? '').contains('annual') ||
        state.activeProductId == MonetizationConfig.yearlyProductId;
    final price = isYearly
        ? MonetizationConfig.yearlyPriceEgp
        : MonetizationConfig.monthlyPriceEgp;
    final period = isYearly ? AppTexts.premiumPerYear : AppTexts.premiumPerMonth;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isYearly ? AppTexts.premiumYearly : AppTexts.premiumMonthly,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${AppTexts.premiumPriceEgp(price)} $period',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.amberTwo,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            state.cancelsAtPeriodEnd && state.expiresAt != null
                ? AppTexts.premiumCancelEnds(
                    DateFormat.yMMMd().format(state.expiresAt!),
                  )
                : state.expiresAt != null
                    ? AppTexts.premiumActiveUntil(
                        DateFormat.yMMMd().format(state.expiresAt!),
                      )
                    : AppTexts.premiumManageHint,
            style: TextStyle(fontSize: 13, color: HomePageTheme.inkMuted),
          ),
          const SizedBox(height: 14),
          if (!state.canCancelInApp && !state.cancelsAtPeriodEnd)
            FilledButton(
              onPressed: openStoreSubscriptions,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary2,
                foregroundColor: Colors.white,
              ),
              child: Text(AppTexts.premiumManage),
            ),
          if (state.canCancelInApp)
            OutlinedButton(
              onPressed: state.purchasePending ? null : onCancel,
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
                      width: 20,
                      height: 20,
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
        ],
      ),
    );
  }
}

String _paymobErrorMessage(String? error) {
  if (error != null && error.trim().isNotEmpty) {
    paymobLog('toast error', error);
  }
  switch (error) {
    case 'invalid_phone':
      return AppTexts.premiumPhoneInvalid;
    case 'paymob_not_configured':
    case 'paymob_intention_failed':
      return AppTexts.premiumPaymobUnavailable;
    case 'paymob_pending':
      return AppTexts.premiumPaymobPending;
    case 'paymob_sign_in_required':
      return AppTexts.premiumPaymobSignIn;
    case 'cancel_use_store':
      return AppTexts.premiumManageHint;
    default:
      if (error != null && error.trim().isNotEmpty) return error;
      return AppTexts.premiumPurchaseFailed;
  }
}

  Future<bool> cancelPremiumSubscription(BuildContext context) async {
  final cubit = context.read<PremiumCubit>();
  final state = cubit.state;
  if (!state.isPremium) return false;
  if (!state.canCancelInApp) {
    await openStoreSubscriptions();
    return false;
  }
  final until = state.expiresAt != null
      ? DateFormat.yMMMd().format(state.expiresAt!)
      : '';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        AppTexts.premiumCancelTitle,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: Text(
        until.isEmpty
            ? AppTexts.premiumCancelBody
            : AppTexts.premiumCancelBodyUntil(until),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            AppTexts.cancel,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            AppTexts.premiumCancelConfirm,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  return cubit.cancelSubscription();
}

Future<void> openStoreSubscriptions() async {
  final uri = Platform.isIOS
      ? Uri.parse('https://apps.apple.com/account/subscriptions')
      : Uri.parse(
          'https://play.google.com/store/account/subscriptions?package=$listePlayStorePackageId',
        );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
