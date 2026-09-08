import 'package:liste/core/utils/enums.dart';

class PlanTemplate {
  const PlanTemplate({
    required this.id,
    required this.titleKey,
    required this.detailKey,
    required this.goalType,
    required this.target,
  });

  final String id;
  final String titleKey;
  final String detailKey;
  final GoalType goalType;
  final int target;
}

const premiumPlanTemplates = [
  PlanTemplate(
    id: 'commute',
    titleKey: 'premium_plan_commute',
    detailKey: 'premium_plan_commute_detail',
    goalType: GoalType.daily,
    target: 2,
  ),
  PlanTemplate(
    id: 'ramadan',
    titleKey: 'premium_plan_ramadan',
    detailKey: 'premium_plan_ramadan_detail',
    goalType: GoalType.daily,
    target: 3,
  ),
  PlanTemplate(
    id: 'study',
    titleKey: 'premium_plan_study',
    detailKey: 'premium_plan_study_detail',
    goalType: GoalType.weekly,
    target: 8,
  ),
];
