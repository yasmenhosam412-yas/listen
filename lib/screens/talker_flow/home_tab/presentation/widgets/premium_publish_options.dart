import 'package:flutter/material.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

enum EpisodeVisibility { public, unlisted, private }

class PremiumPublishOptions extends StatelessWidget {
  const PremiumPublishOptions({
    super.key,
    required this.visibility,
    required this.scheduledAt,
    required this.earlyAccessUntil,
    required this.priorityReview,
    required this.onVisibility,
    required this.onSchedule,
    required this.onEarlyAccess,
    required this.onPriority,
  });

  final EpisodeVisibility visibility;
  final DateTime? scheduledAt;
  final DateTime? earlyAccessUntil;
  final bool priorityReview;
  final ValueChanged<EpisodeVisibility> onVisibility;
  final ValueChanged<DateTime?> onSchedule;
  final ValueChanged<DateTime?> onEarlyAccess;
  final ValueChanged<bool> onPriority;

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
    final premium = PremiumAccess.isPremium(context);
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
              Text(
                AppTexts.premiumPublishOptions,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const Spacer(),
              if (!premium) const Icon(Icons.lock_rounded, size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(AppTexts.premiumVisibilityPublic),
                selected: visibility == EpisodeVisibility.public,
                onSelected: (_) {
                  if (!PremiumAccess.isPremium(context) &&
                      visibility != EpisodeVisibility.public) {
                    PremiumAccess.guard(context);
                    return;
                  }
                  onVisibility(EpisodeVisibility.public);
                },
              ),
              ChoiceChip(
                label: Text(AppTexts.premiumVisibilityUnlisted),
                selected: visibility == EpisodeVisibility.unlisted,
                onSelected: (_) {
                  if (!PremiumAccess.guard(context)) return;
                  onVisibility(EpisodeVisibility.unlisted);
                },
              ),
              ChoiceChip(
                label: Text(AppTexts.premiumVisibilityPrivate),
                selected: visibility == EpisodeVisibility.private,
                onSelected: (_) {
                  if (!PremiumAccess.guard(context)) return;
                  onVisibility(EpisodeVisibility.private);
                },
              ),
            ],
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppTexts.premiumSchedule),
            subtitle: Text(
              scheduledAt == null
                  ? AppTexts.premiumScheduleNow
                  : scheduledAt.toString(),
            ),
            trailing: const Icon(Icons.schedule_rounded),
            onTap: () => _pick(context, scheduledAt, onSchedule),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppTexts.premiumEarlyAccess),
            subtitle: Text(
              earlyAccessUntil == null
                  ? AppTexts.premiumEarlyAccessOff
                  : earlyAccessUntil.toString(),
            ),
            onTap: () => _pick(context, earlyAccessUntil, onEarlyAccess),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppTexts.premiumPriorityReview),
            value: priorityReview,
            onChanged: (v) {
              if (!PremiumAccess.guard(context)) return;
              onPriority(v);
            },
          ),
        ],
      ),
    );
  }
}
