import 'package:flutter/material.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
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

  Future<void> _load() async {
    final info = await _store.getInfo();
    if (mounted) {
      setState(() {
        _info = info;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.listeningStreak),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: _loading
              ? const SizedBox(
                  height: 88,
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
                              colors: _info.currentStreak > 0
                                  ? [Colors.deepOrange, Colors.orange.shade700]
                                  : [Colors.grey.shade500, Colors.grey.shade400],
                            ),
                            borderRadius: BorderRadius.circular(14),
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
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: HomePageTheme.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _info.listenedToday
                                    ? AppTexts.streakKeepGoing
                                    : AppTexts.streakListenToday,
                                style: TextStyle(
                                  color: HomePageTheme.inkPrimary.withValues(alpha: 0.55),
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
                              color: AppColors.amber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  AppTexts.streakBest,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                                  ),
                                ),
                                Text(
                                  '${_info.longestStreak}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.amberTwo,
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
                        final day = DateTime.now().subtract(Duration(days: 6 - i));
                        final label = _weekdayShort(context, day.weekday);
                        return Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? AppColors.primary2
                                    : HomePageTheme.canvas,
                                border: active
                                    ? null
                                    : Border.all(color: HomePageTheme.hairline),
                              ),
                              child: active
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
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
                                color: HomePageTheme.inkPrimary.withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  String _weekdayShort(BuildContext context, int weekday) {
    const en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const ar = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final labels = isAr ? ar : en;
    return labels[(weekday - 1) % 7];
  }
}
