import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/widgets/streak_share_poster.dart';
import 'section_header.dart';

class ListeningStreakCard extends StatefulWidget {
  const ListeningStreakCard({super.key});

  @override
  State<ListeningStreakCard> createState() => _ListeningStreakCardState();
}

class _ListeningStreakCardState extends State<ListeningStreakCard> {
  final _store = ListeningStreakStore();
  ListeningStreakInfo _info = ListeningStreakInfo.empty;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _shareStreak() async {
    if (_info.currentStreak <= 0) return;
    HapticFeedback.selectionClick();
    await showStreakShareSheet(context: context, info: _info);
  }

  Future<void> _load() async {
    final premium = PremiumAccess.unlocksNonCore(context);
    final info = await _store.getInfo(
      freezeLimit: PremiumAccess.streakFreezes(premium),
    );
    if (mounted) {
      setState(() {
        _info = info;
        _loading = false;
      });
    }
  }

  Future<void> _freeze() async {
    if (!PremiumAccess.guard(context, toast: AppTexts.premiumStreakFreezeLocked)) {
      return;
    }
    final ok = await _store.useFreeze(
      monthlyLimit: MonetizationConfig.premiumStreakFreezesPerMonth,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppTexts.premiumStreakFreezeNone)),
      );
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final lit = _info.currentStreak > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: AppTexts.listeningStreak,
          trailing: lit ? AppTexts.share : null,
          trailingIcon: lit ? Icons.ios_share_rounded : null,
          onTrailingTap: lit ? _shareStreak : null,
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: lit
                  ? const [
                      Color(0xFF2A0E08),
                      Color(0xFF1B0B06),
                      Color(0xFF4A160A),
                    ]
                  : [
                      HomePageTheme.surface,
                      HomePageTheme.surface,
                    ],
            ),
            border: Border.all(
              color: lit
                  ? AppColors.amberTwo.withValues(alpha: 0.28)
                  : HomePageTheme.hairline,
            ),
            boxShadow: lit
                ? [
                    BoxShadow(
                      color: const Color(0xFFE85D04).withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : HomePageTheme.cardShadow,
          ),
          child: _loading
              ? SizedBox(
                  height: 88,
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: lit ? AppColors.amberTwo : AppColors.primary2,
                      ),
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: lit
                                  ? const [
                                      Color(0xFFFF6B35),
                                      Color(0xFFFFB441),
                                    ]
                                  : [
                                      Colors.grey.shade500,
                                      Colors.grey.shade400,
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: lit
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFFF6B35)
                                          .withValues(alpha: 0.45),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            _info.listenedToday
                                ? Icons.local_fire_department_rounded
                                : Icons.local_fire_department_outlined,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppTexts.streakDaysCount(_info.currentStreak),
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: lit
                                      ? Colors.white
                                      : HomePageTheme.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _info.listenedToday
                                    ? AppTexts.streakKeepGoing
                                    : AppTexts.streakListenToday,
                                style: TextStyle(
                                  color: lit
                                      ? const Color(0xFFFFD7A8)
                                      : HomePageTheme.inkPrimary.withValues(
                                          alpha: 0.55,
                                        ),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_info.longestStreak > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: lit
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : AppColors.amber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: lit
                                  ? Border.all(
                                      color: AppColors.amberTwo.withValues(
                                        alpha: 0.35,
                                      ),
                                    )
                                  : null,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  AppTexts.streakBest,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: lit
                                        ? Colors.white.withValues(alpha: 0.55)
                                        : HomePageTheme.inkPrimary.withValues(
                                            alpha: 0.5,
                                          ),
                                  ),
                                ),
                                Text(
                                  '${_info.longestStreak}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: lit
                                        ? AppColors.amberTwo
                                        : AppColors.amberTwo,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (i) {
                        final active = _info.last7DaysActive[i];
                        final day = DateTime.now().subtract(
                          Duration(days: 6 - i),
                        );
                        final label = streakWeekdayShort(context, day.weekday);
                        return Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? (lit
                                          ? AppColors.amberTwo
                                          : AppColors.primary2)
                                    : (lit
                                          ? Colors.white.withValues(alpha: 0.08)
                                          : HomePageTheme.canvas),
                                border: active
                                    ? null
                                    : Border.all(
                                        color: lit
                                            ? Colors.white.withValues(
                                                alpha: 0.18,
                                              )
                                            : HomePageTheme.hairline,
                                      ),
                              ),
                              child: active
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: lit
                                          ? const Color(0xFF3A1208)
                                          : Colors.white,
                                      size: 16,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: lit
                                    ? Colors.white.withValues(alpha: 0.55)
                                    : HomePageTheme.inkPrimary.withValues(
                                        alpha: 0.45,
                                      ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _freeze,
                      icon: const Icon(Icons.ac_unit_rounded, size: 18),
                      label: Text(
                        AppTexts.premiumStreakFreezeRemaining(
                          _info.freezesRemaining,
                        ),
                      ),
                    ),
                    if (lit) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _shareStreak,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.amberTwo,
                            foregroundColor: const Color(0xFF3A1208),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.ios_share_rounded, size: 18),
                          label: Text(
                            AppTexts.share,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
