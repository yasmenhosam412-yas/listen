import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class HomePopularLoadErrorSliver extends StatelessWidget {
  const HomePopularLoadErrorSliver({
    super.key,
    required this.state,
    required this.onRetry,
  });

  final HomeState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final msg = messageForPopularFirstLoadFailure(state);
    return SliverToBoxAdapter(
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.large,
            vertical: AppPadding.xlarge,
          ),
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 44,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 20),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  text: AppTexts.tryAgain,
                  onPressed: onRetry,
                  backgroundColor: AppColors.primary2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePopularEmptySliver extends StatelessWidget {
  const HomePopularEmptySliver({super.key, required this.onReload});

  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.large,
            vertical: AppPadding.xlarge,
          ),
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.podcasts_outlined,
                size: 40,
                color: Colors.grey.shade500,
              ),
              const SizedBox(height: 20),
              Text(
                AppTexts.noPodcastsFound,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  text: AppTexts.reload,
                  onPressed: onReload,
                  backgroundColor: AppColors.primary2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePopularPaginationErrorSliver extends StatelessWidget {
  const HomePopularPaginationErrorSliver({
    super.key,
    required this.state,
    required this.onRetry,
  });

  final HomeState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        child: Center(
          child: Column(
            children: [
              Text(
                messageForPopularPaginationFailure(state),
                textAlign: TextAlign.center,
                style: AppTextStyles.font14Black.copyWith(
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(AppTexts.tryAgain),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary2,
                  side: const BorderSide(color: HomePageTheme.hairline),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePopularLoadingMoreSliver extends StatelessWidget {
  const HomePopularLoadingMoreSliver({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
        child: Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary2,
            ),
          ),
        ),
      ),
    );
  }
}
