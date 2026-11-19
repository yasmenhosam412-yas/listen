import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PremiumPublishOptions extends StatelessWidget {
  const PremiumPublishOptions({
    super.key,
    required this.scheduledAt,
    required this.onSchedule,
  });

  final DateTime? scheduledAt;
  final ValueChanged<DateTime?> onSchedule;

  Future<void> _pick(
    BuildContext context,
    DateTime? current,
    ValueChanged<DateTime?> onChanged,
  ) async {
    if (!PremiumAccess.guard(context)) return;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: current ?? now.add(const Duration(hours: 2)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current ?? now.add(const Duration(hours: 2))),
    );
    if (time == null) return;
    onChanged(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final premium = PremiumAccess.unlocksNonCore(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.premiumPublishOptions,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppTexts.premiumPublishOptionsHint,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!premium) const Icon(Icons.lock_rounded, size: 16),
            ],
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppTexts.premiumSchedule),
            subtitle: Text(
              scheduledAt == null
                  ? AppTexts.premiumScheduleNow
                  : DateFormat.yMMMd(context.locale.toString())
                      .add_jm()
                      .format(scheduledAt!),
            ),
            trailing: const Icon(Icons.schedule_rounded),
            onTap: () => _pick(context, scheduledAt, onSchedule),
          ),
        ],
      ),
    );
  }
}
