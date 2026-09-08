import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/plan_templates.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/widgets/custom_elevated_button.dart';
import '../../../../../core/utils/enums.dart';

Future<bool?> createPlan(BuildContext context, List<Genre> cats) async {
  return await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      GoalType selectedGoalType = GoalType.daily;

      int dailyGoal = 0;
      int weeklyGoal = 0;
      int monthlyGoal = 0;
      int yearlyGoal = 0;

      return StatefulBuilder(
        builder: (context, setSheetState) {
          int getCurrentValue() {
            switch (selectedGoalType) {
              case GoalType.daily:
                return dailyGoal;
              case GoalType.weekly:
                return weeklyGoal;
              case GoalType.monthly:
                return monthlyGoal;
              case GoalType.yearly:
                return yearlyGoal;
            }
          }

          void updateValue(int value) {
            switch (selectedGoalType) {
              case GoalType.daily:
                dailyGoal = value;
                break;
              case GoalType.weekly:
                weeklyGoal = value;
                break;
              case GoalType.monthly:
                monthlyGoal = value;
                break;
              case GoalType.yearly:
                yearlyGoal = value;
                break;
            }
          }

          Widget buildCounter() {
            final value = getCurrentValue();

            return Card(
              color: Colors.grey.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _goalLabel(selectedGoalType),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: value > 0
                              ? () => setSheetState(() {
                                  updateValue(value - 1);
                                })
                              : null,
                          icon: const Icon(Icons.remove_circle),
                          color: AppColors.primary,
                        ),
                        Container(
                          width: 40,
                          alignment: Alignment.center,
                          child: Text(
                            value.toString(),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setSheetState(() {
                            updateValue(value + 1);
                          }),
                          icon: const Icon(Icons.add_circle),
                          color: AppColors.primary2,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          Widget buildGoalSelector() {
            return Wrap(
              spacing: 8,
              children: GoalType.values.map((type) {
                final isSelected = selectedGoalType == type;
                return ChoiceChip(
                  backgroundColor: Colors.white,
                  label: Text(
                  _goalLabel(type),
                    style: isSelected
                        ? AppTextStyles.font14White
                        : AppTextStyles.font14Black,
                  ),
                  selected: isSelected,
                  showCheckmark: false,
                  selectedColor: AppColors.primary2,
                  onSelected: (_) {
                    setSheetState(() {
                      selectedGoalType = type;
                    });
                  },
                );
              }).toList(),
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppTexts.createPlan,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                buildGoalSelector(),

                const SizedBox(height: 16),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    AppTexts.premiumPlanTemplates,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final template in premiumPlanTemplates)
                      ActionChip(
                        label: Text(template.titleKey.tr()),
                        onPressed: () {
                          if (!PremiumAccess.guard(
                            context,
                            toast: AppTexts.premiumPlanTemplatesLocked,
                          )) {
                            return;
                          }
                          setSheetState(() {
                            selectedGoalType = template.goalType;
                            updateValue(template.target);
                          });
                        },
                      ),
                  ],
                ),

                const SizedBox(height: 20),

                buildCounter(),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: CustomElevatedButton(
                    text: AppTexts.next,
                    backgroundColor: AppColors.primary2,
                    onPressed: () async {
                      final value = getCurrentValue();

                      if (value == 0) {
                        Toasts.displayToast(
                          "please_set_goal".tr(args: [selectedGoalType.name.tr()]),
                        );
                        return;
                      }

                      final result = await context.pushNamed<bool>(
                        Routes.startPlan,
                        extra: {
                          "target": value,
                          "type": selectedGoalType,
                          "cats": cats,
                        },
                      );

                      if (context.mounted) {
                        Navigator.pop(context, result ?? false);
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

String _goalLabel(GoalType type) {
  switch (type) {
    case GoalType.daily:
      return AppTexts.dailyGoal;
    case GoalType.weekly:
      return AppTexts.weeklyGoal;
    case GoalType.monthly:
      return AppTexts.monthlyGoal;
    case GoalType.yearly:
      return AppTexts.yearlyGoal;
  }
}
