import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class QuranReciterFilters extends StatelessWidget {
  const QuranReciterFilters({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final QuranReciter selected;
  final ValueChanged<QuranReciter> onSelected;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PremiumCubit, PremiumState>(
      buildWhen: (prev, next) => prev.isPremium != next.isPremium,
      builder: (context, premiumState) {
        final isPremium = premiumState.isPremium;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 0, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 16, bottom: 6),
                child: HomeSectionHeader(title: AppTexts.quranReciter),
              ),
              if (!isPremium)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 16, bottom: 10),
                  child: Text(
                    AppTexts.quranReciterPremiumHint(
                      quranReciters.where((r) => !r.requiresPremium).length,
                      quranReciters.where((r) => r.requiresPremium).length,
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                )
              else
                const SizedBox(height: 4),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsetsDirectional.only(end: 16),
                  physics: const BouncingScrollPhysics(),
                  itemCount: quranReciters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final reciter = quranReciters[index];
                    final isSelected = reciter.id == selected.id;
                    final locked = reciter.isLockedFor(isPremium);
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelected(reciter);
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primary2,
                                    ],
                                  )
                                : null,
                            color: isSelected ? null : HomePageTheme.surface,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : locked
                                  ? AppColors.amberTwo.withValues(alpha: 0.55)
                                  : AppColors.primary2.withValues(alpha: 0.22),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (locked) ...[
                                Icon(
                                  Icons.lock_rounded,
                                  size: 13,
                                  color: AppColors.amberTwo,
                                ),
                                const SizedBox(width: 5),
                              ],
                              Text(
                                reciter.nameFor(context),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : locked
                                      ? HomePageTheme.inkPrimary.withValues(
                                          alpha: 0.72,
                                        )
                                      : HomePageTheme.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
