import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';

/// Premium feature gates. Free basics stay open: search, background play,
/// favorites, 3 reciters, 3 downloads, 3 publishes, likes/comments, basic duels.
///
/// While [MonetizationConfig.sellListenerCoreOnly] is true, only offline
/// downloads, Listen+, and Continue+ are enforced via [guardListenerCore].
abstract final class PremiumAccess {
  static bool isPremium(BuildContext context) {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled) {
      return true;
    }
    try {
      return context.read<PremiumCubit>().state.isPremium;
    } catch (_) {
      return false;
    }
  }

  /// Non-core gates (clubs, Quran extras, speeds, studio, …) stay open while
  /// we only monetize listener core.
  static bool unlocksNonCore(BuildContext context) {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled ||
        MonetizationConfig.sellListenerCoreOnly) {
      return true;
    }
    return isPremium(context);
  }

  static void openPaywall(BuildContext context) {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled) {
      return;
    }
    context.push(Routes.premium);
  }

  static bool guard(BuildContext context, {String? toast}) {
    if (MonetizationConfig.sellListenerCoreOnly ||
        !MonetizationConfig.subscriptionsEnabled) {
      return true;
    }
    if (MonetizationConfig.allFree || isPremium(context)) return true;
    Toasts.displayToast(toast ?? AppTexts.premiumFeatureLocked);
    openPaywall(context);
    return false;
  }

  /// Offline downloads + Listen+ (and related notes/moments entry points).
  static bool guardListenerCore(BuildContext context, {String? toast}) {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled ||
        isPremium(context)) {
      return true;
    }
    Toasts.displayToast(toast ?? AppTexts.premiumFeatureLocked);
    openPaywall(context);
    return false;
  }

  static int challengeLimit(bool premium) => premium
      ? MonetizationConfig.premiumConcurrentChallenges
      : MonetizationConfig.freeConcurrentChallenges;

  static int streakFreezes(bool premium) => premium
      ? MonetizationConfig.premiumStreakFreezesPerMonth
      : MonetizationConfig.freeStreakFreezesPerMonth;
}
