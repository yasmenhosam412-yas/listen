import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';

import '../../main.dart';

String formatSleepCountdown(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

Future<void> showSleepTimerSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final isDark = theme.brightness == Brightness.dark;
      final isPremium = sheetContext.read<PremiumCubit>().unlocksNonCore;
      final options = isPremium
          ? MonetizationConfig.premiumSleepTimerMinutes
          : [
              ...MonetizationConfig.freeSleepTimerMinutes,
              ...MonetizationConfig.premiumSleepTimerMinutes.where(
                (m) => !MonetizationConfig.freeSleepTimerMinutes.contains(m),
              ),
            ];

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: BlocBuilder<SleepTimerCubit, SleepTimerState>(
            builder: (_, state) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppTexts.sleepTimerTitle,
                    style: (isDark
                            ? AppTextStyles.font16White
                            : AppTextStyles.font16Black)
                        .copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppTexts.sleepTimerSubtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  if (state.isActive) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary2.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary2.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            color: AppColors.primary2,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppTexts.sleepTimerActive,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                  ),
                                ),
                                Text(
                                  formatSleepCountdown(
                                    state.secondsRemaining ?? 0,
                                  ),
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              context.read<SleepTimerCubit>().cancel();
                              Navigator.of(sheetContext).pop();
                            },
                            child: Text(AppTexts.sleepTimerTurnOff),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    AppTexts.sleepTimerChoose,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white60 : Colors.black45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options.map((minutes) {
                      final locked =
                          !isPremium &&
                          !MonetizationConfig.freeSleepTimerMinutes.contains(
                            minutes,
                          );
                      return ActionChip(
                        avatar: locked
                            ? Icon(
                                Icons.lock_rounded,
                                size: 16,
                                color: AppColors.amberTwo,
                              )
                            : null,
                        label: Text(AppTexts.sleepTimerMinutes(minutes)),
                        onPressed: () {
                          if (locked) {
                            Navigator.of(sheetContext).pop();
                            if (context.mounted) {
                              PremiumAccess.openPaywall(context);
                            }
                            return;
                          }
                          context.read<SleepTimerCubit>().start(
                            Duration(minutes: minutes),
                            onElapsed: () async {
                              await audioHandler.pause();
                              Toasts.displayToast(AppTexts.sleepTimerEnded);
                            },
                          );
                          Navigator.of(sheetContext).pop();
                        },
                        backgroundColor: isDark
                            ? Colors.grey.shade800
                            : Colors.grey.shade100,
                        side: BorderSide(
                          color: locked
                              ? AppColors.amber.withValues(alpha: 0.5)
                              : theme.dividerColor,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}
