import 'package:flutter/material.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xff1e1e1e) : Colors.white;
    final border = isDark ? Colors.grey.shade800 : Colors.grey.shade200;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: AppTexts.listeningStreak),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: _loading
              ? const SizedBox(
                  height: 88,
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _info.currentStreak > 0
                                  ? [Colors.deepOrange, Colors.orange.shade700]
                                  : [Colors.grey.shade600, Colors.grey.shade500],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            _info.listenedToday
                                ? Icons.local_fire_department_rounded
                                : Icons.local_fire_department_outlined,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppTexts.streakDaysCount(_info.currentStreak),
                                style: (isDark
                                        ? AppTextStyles.font16White
                                        : AppTextStyles.font16Black)
                                    .copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _info.listenedToday
                                    ? AppTexts.streakKeepGoing
                                    : AppTexts.streakListenToday,
                                style: TextStyle(
                                  color: isDark ? Colors.white60 : Colors.black54,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_info.longestStreak > 0)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppTexts.streakBest,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? Colors.white54 : Colors.black45,
                                ),
                              ),
                              Text(
                                '${_info.longestStreak}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.amber,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (i) {
                        final active = _info.last7DaysActive[i];
                        final day = DateTime.now()
                            .subtract(Duration(days: 6 - i));
                        final label = _weekdayShort(context, day.weekday);
                        return Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? AppColors.primary2
                                    : (isDark
                                        ? Colors.white12
                                        : Colors.grey.shade200),
                                border: active
                                    ? null
                                    : Border.all(
                                        color: isDark
                                            ? Colors.white24
                                            : Colors.grey.shade300,
                                      ),
                              ),
                              child: active
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white54 : Colors.black45,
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
