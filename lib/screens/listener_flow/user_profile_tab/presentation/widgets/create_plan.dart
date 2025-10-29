import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/toasts.dart';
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
      int dailyGoal = 0;
      int weeklyGoal = 0;
      int monthlyGoal = 0;
      int yearlyGoal = 0;

      return StatefulBuilder(
        builder: (context, setSheetState) {
          Widget buildCounter(
              String label,
              int value,
              VoidCallback onIncrement,
              VoidCallback onDecrement,
              ) {
            return Card(
              color: Colors.grey.shade50,
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        )),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (value > 0) onDecrement();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.remove_circle),
                          color: AppColors.primary,
                        ),
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            value.toString(),
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            onIncrement();
                            setSheetState(() {});
                          },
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
                const Text(
                  "🎧 Create Listening Plan",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                buildCounter("Daily Goal", dailyGoal, () => dailyGoal++, () => dailyGoal--),
                buildCounter("Weekly Goal", weeklyGoal, () => weeklyGoal++, () => weeklyGoal--),
                buildCounter("Monthly Goal", monthlyGoal, () => monthlyGoal++, () => monthlyGoal--),
                buildCounter("Yearly Goal", yearlyGoal, () => yearlyGoal++, () => yearlyGoal--),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: CustomElevatedButton(
                    text: "Next",
                    backgroundColor: AppColors.primary2,
                    onPressed: () async {
                      if (dailyGoal == 0 &&
                          weeklyGoal == 0 &&
                          monthlyGoal == 0 &&
                          yearlyGoal == 0) {
                        Toasts.displayToast("Please target at least 1 podcast");
                        return;
                      }

                      await context.pushNamed(
                        Routes.startPlan,
                        extra: {
                          "total": dailyGoal + weeklyGoal + monthlyGoal + yearlyGoal,
                          "yearly": yearlyGoal,
                          "weekly": weeklyGoal,
                          "monthly": monthlyGoal,
                          "daily": dailyGoal,
                          "cats": cats,
                        },
                      );

                      // ✅ return success when finished
                      if (context.mounted) Navigator.pop(context, true);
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
