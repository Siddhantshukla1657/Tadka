import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';

/// Bottom sheet that shows all meals for a specific locked calendar day,
/// with options to delete the day or the entire plan.
class DayDetailSheet extends StatelessWidget {
  final DateTime date;
  final MealPlan plan;
  final List<PlannedMeal> meals;

  const DayDetailSheet({
    super.key,
    required this.date,
    required this.plan,
    required this.meals,
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime date,
    required MealPlan plan,
    required List<PlannedMeal> meals,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DayDetailSheet(date: date, plan: plan, meals: meals),
    );
  }

  int get _dayIndex {
    final planStart = DateTime(
      plan.startDate.year,
      plan.startDate.month,
      plan.startDate.day,
    );
    final d = DateTime(date.year, date.month, date.day);
    return d.difference(planStart).inDays;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.castIron : Colors.white;
    final cardColor = isDark ? AppTheme.castIronCard : const Color(0xFFF9FBF9);
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    final formattedDate = DateFormat('EEEE, d MMMM yyyy').format(date);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.lock_rounded, color: primaryColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${meals.length} meals planned · Day ${_dayIndex + 1} of ${plan.durationDays}',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Meal list
          ...meals.map((meal) {
            final dotColor = _dotColor(meal.mealType);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal.recipe.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Text(
                              meal.mealType,
                              style: TextStyle(fontSize: 11, color: textSecondary),
                            ),
                            const SizedBox(width: 8),
                            AppTheme.buildDietBadge(
                              meal.recipe.dietType,
                              isDark: isDark,
                              fontSize: 10,
                              iconSize: 10,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '₹${meal.estimatedCost.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 6),

          // Action buttons
          Consumer(
            builder: (context, ref, _) {
              return Row(
                children: [
                  // Delete this day
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final confirmed = await _confirmDelete(context, isDark,
                            bgColor, borderColor, textPrimary, textSecondary,
                            title: 'Delete this day?',
                            message: 'This will remove all ${meals.length} meals for ${DateFormat('d MMM').format(date)}.');
                        if (confirmed == true) {
                          ref
                              .read(allMealPlansProvider.notifier)
                              .deleteDay(plan.id, _dayIndex);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: const Text('Delete Day'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.chili,
                        side: BorderSide(color: AppTheme.chili.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Delete entire plan
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final confirmed = await _confirmDelete(context, isDark,
                            bgColor, borderColor, textPrimary, textSecondary,
                            title: 'Delete entire plan?',
                            message: 'This will remove all ${plan.durationDays} days of this meal plan. This cannot be undone.');
                        if (confirmed == true) {
                          ref
                              .read(allMealPlansProvider.notifier)
                              .deletePlan(plan.id);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.delete_forever_rounded, size: 17),
                      label: const Text('Delete Plan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.chili,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDelete(
    BuildContext context,
    bool isDark,
    Color bgColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary, {
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w800, fontSize: 16, color: textPrimary)),
        content: Text(message,
            style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel',
                style: TextStyle(color: textSecondary, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.chili,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Color _dotColor(String type) {
    switch (type) {
      case 'Breakfast':
        return Colors.orange.shade600;
      case 'Lunch':
        return Colors.teal.shade600;
      case 'Dinner':
        return Colors.indigo.shade600;
      default:
        return Colors.pink.shade600;
    }
  }
}
