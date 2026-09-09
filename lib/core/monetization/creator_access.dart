import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';

abstract final class CreatorAccess {
  static bool isPremium(BuildContext context) {
    if (MonetizationConfig.allFree) return true;
    try {
      return context.read<PremiumCubit>().state.isPremium;
    } catch (_) {
      return false;
    }
  }

  static bool canPublishEpisode(BuildContext context, int publishedCount) {
    if (isPremium(context)) return true;
    return publishedCount < MonetizationConfig.freeCreatorEpisodeLimit;
  }

  static bool canUseRss(BuildContext context) => isPremium(context);

  static bool canPublishArticle(BuildContext context, int articleCount) {
    if (isPremium(context)) return true;
    return articleCount < MonetizationConfig.freeCreatorArticleLimit;
  }

  static bool canPublishNote(BuildContext context) => isPremium(context);

  static void openPaywall(BuildContext context) {
    if (MonetizationConfig.allFree) return;
    context.push(Routes.premium);
  }

  static bool guardEpisode(
    BuildContext context, {
    required int publishedCount,
    required bool isRss,
  }) {
    if (MonetizationConfig.allFree) return true;
    if (isRss && !canUseRss(context)) {
      Toasts.displayToast(AppTexts.premiumCreatorRssLimit);
      openPaywall(context);
      return false;
    }
    if (!canPublishEpisode(context, publishedCount)) {
      Toasts.displayToast(
        AppTexts.premiumCreatorEpisodeLimit(
          MonetizationConfig.freeCreatorEpisodeLimit,
        ),
      );
      openPaywall(context);
      return false;
    }
    return true;
  }

  static bool guardArticle(BuildContext context, {required int articleCount}) {
    if (MonetizationConfig.allFree) return true;
    if (canPublishArticle(context, articleCount)) return true;
    Toasts.displayToast(
      AppTexts.premiumCreatorArticleLimit(
        MonetizationConfig.freeCreatorArticleLimit,
      ),
    );
    openPaywall(context);
    return false;
  }

  static bool guardNote(BuildContext context) {
    if (MonetizationConfig.allFree) return true;
    if (canPublishNote(context)) return true;
    Toasts.displayToast(AppTexts.premiumCreatorNoteLimit);
    openPaywall(context);
    return false;
  }
}
