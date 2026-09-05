import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
import 'day_detail_sheet.dart';

/// Profile / My Plans screen — lists all saved meal plans, allows per-day
/// and full-plan deletion, and launches the onboarding flow to add more plans.
class MyPlansScreen extends ConsumerWidget {
  const MyPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(allMealPlansProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Plans',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              plans.isEmpty
                  ? 'No plans yet'
                  : '${plans.length} plan${plans.length == 1 ? '' : 's'} · ${_totalDays(plans)} days total',
              style: TextStyle(fontSize: 12, color: textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _startNewPlan(context, plans),
            icon: Icon(Icons.add_rounded, size: 18, color: primaryColor),
            label: Text(
              'New Plan',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: primaryColor, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: plans.isEmpty
          ? _buildEmpty(context, isDark, primaryColor, textPrimary, textSecondary)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: plans.length,
              itemBuilder: (context, i) =>
                  _PlanCard(plan: plans[i], isDark: isDark),
            ),
      floatingActionButton: plans.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _startNewPlan(context, plans),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Plan More Days',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              elevation: 2,
            )
          : null,
    );
  }

  int _totalDays(List<MealPlan> plans) =>
      plans.fold(0, (sum, p) => sum + p.durationDays);

  void _startNewPlan(BuildContext context, List<MealPlan> existingPlans) {
    // Compute all already-covered dates to pass to onboarding
    final covered = <DateTime>{};
    for (final plan in existingPlans) {
      for (int i = 0; i < plan.durationDays; i++) {
        final d = plan.startDate.add(Duration(days: i));
        covered.add(DateTime(d.year, d.month, d.day));
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OnboardingScreen(blockedDates: covered),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, bool isDark, Color primaryColor,
      Color textPrimary, Color textSecondary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.calendar_month_outlined,
                  size: 40, color: primaryColor),
            ),
            const SizedBox(height: 20),
            Text(
              'No Meal Plans Yet',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary),
            ),
            const SizedBox(height: 10),
            Text(
              'Create your first meal plan to get started. You can always come back here to manage, edit, or delete plans.',
              textAlign: TextAlign.center,
              style:
                  TextStyle(fontSize: 13, color: textSecondary, height: 1.5),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () => _startNewPlan(context, []),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create First Plan',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Plan Card ───────────────────────────────────────────────────────────────

class _PlanCard extends ConsumerStatefulWidget {
  final MealPlan plan;
  final bool isDark;

  const _PlanCard({required this.plan, required this.isDark});

  @override
  ConsumerState<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends ConsumerState<_PlanCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final isDark = widget.isDark;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final cardInner = isDark ? AppTheme.castIron : const Color(0xFFF9FBF9);

    final dateFormat = DateFormat('d MMM');
    final startStr = dateFormat.format(plan.startDate);
    final endStr =
        dateFormat.format(plan.startDate.add(Duration(days: plan.durationDays - 1)));

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final planStart = DateTime(plan.startDate.year, plan.startDate.month, plan.startDate.day);
    final planEnd = planStart.add(Duration(days: plan.durationDays - 1));

    String statusLabel;
    Color statusColor;
    if (todayDate.isAfter(planEnd)) {
      statusLabel = 'Completed';
      statusColor = AppTheme.textSecondaryLight;
    } else if (!todayDate.isBefore(planStart)) {
      statusLabel = 'Active';
      statusColor = primaryColor;
    } else {
      statusLabel = 'Upcoming';
      statusColor = AppTheme.turmeric;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Plan header
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Calendar icon
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.calendar_month_rounded,
                        color: primaryColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$startStr – $endStr',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.sunny_snowing,
                                size: 12, color: textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              '${plan.durationDays} days · ${plan.meals.length} meals · ₹${plan.totalEstimatedCost.toStringAsFixed(0)}',
                              style: TextStyle(
                                  fontSize: 12, color: textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ),

          // Expanded: list of days
          if (_expanded) ...[
            Divider(height: 1, color: borderColor),
            ...List.generate(plan.durationDays, (dayIdx) {
              final dayDate = plan.startDate.add(Duration(days: dayIdx));
              final dayMeals = plan.mealsForDay(dayIdx);
              final isToday = DateTime(dayDate.year, dayDate.month, dayDate.day)
                  .isAtSameMomentAs(todayDate);

              return _DayRow(
                plan: plan,
                dayIndex: dayIdx,
                dayDate: dayDate,
                meals: dayMeals,
                isToday: isToday,
                isDark: isDark,
                cardInner: cardInner,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                primaryColor: primaryColor,
              );
            }),

            // Delete plan button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: surfaceColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: borderColor),
                      ),
                      title: Text('Delete this plan?',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                              fontSize: 16)),
                      content: Text(
                          'All ${plan.durationDays} days and ${plan.meals.length} meals will be permanently removed.',
                          style: TextStyle(
                              color: textSecondary, fontSize: 13, height: 1.4)),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text('Cancel',
                                style: TextStyle(color: textSecondary))),
                        ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.chili,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              elevation: 0),
                          child: const Text('Delete',
                              style:
                                  TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    ref.read(allMealPlansProvider.notifier).deletePlan(plan.id);
                  }
                },
                icon: const Icon(Icons.delete_forever_rounded, size: 17),
                label: const Text('Delete Entire Plan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.chili,
                  side: BorderSide(color: AppTheme.chili.withValues(alpha: 0.4)),
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Day Row ─────────────────────────────────────────────────────────────────

class _DayRow extends ConsumerWidget {
  final MealPlan plan;
  final int dayIndex;
  final DateTime dayDate;
  final List<PlannedMeal> meals;
  final bool isToday;
  final bool isDark;
  final Color cardInner;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color primaryColor;

  const _DayRow({
    required this.plan,
    required this.dayIndex,
    required this.dayDate,
    required this.meals,
    required this.isToday,
    required this.isDark,
    required this.cardInner,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormat = DateFormat('EEE, d MMM');
    return Dismissible(
      key: Key('day_${plan.id}_$dayIndex'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppTheme.chili.withValues(alpha: 0.12),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppTheme.chili, size: 24),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: isDark ? AppTheme.castIronCard : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: borderColor),
            ),
            title: Text('Delete ${DateFormat('d MMM').format(dayDate)}?',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    fontSize: 16)),
            content: Text(
                'All ${meals.length} meals for this day will be removed.',
                style: TextStyle(
                    color: textSecondary, fontSize: 13, height: 1.4)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text('Cancel',
                      style: TextStyle(color: textSecondary))),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.chili,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0),
                child: const Text('Delete',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) {
        ref.read(allMealPlansProvider.notifier).deleteDay(plan.id, dayIndex);
      },
      child: InkWell(
        onTap: () => DayDetailSheet.show(
          context,
          date: dayDate,
          plan: plan,
          meals: meals,
        ),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: cardInner,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isToday
                  ? primaryColor.withValues(alpha: 0.5)
                  : borderColor,
              width: isToday ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              // Date badge
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isToday
                      ? primaryColor
                      : primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('EEE').format(dayDate).toUpperCase(),
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        color: isToday ? Colors.white70 : textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Text(
                      DateFormat('d').format(dayDate),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isToday ? Colors.white : primaryColor,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          dateFormat.format(dayDate),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        if (isToday) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Today',
                              style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meals.map((m) => m.recipe.title).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
