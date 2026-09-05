import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/models/user_constraints.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../domain/planning_engine.dart';
import 'meal_swap_sheet.dart';
import 'extend_plan_sheet.dart';

class PlanConfirmationScreen extends ConsumerStatefulWidget {
  final MealPlan plan;

  const PlanConfirmationScreen({super.key, required this.plan});

  @override
  ConsumerState<PlanConfirmationScreen> createState() =>
      _PlanConfirmationScreenState();
}

class _PlanConfirmationScreenState
    extends ConsumerState<PlanConfirmationScreen> {
  /// Which days are currently being regenerated
  final Set<int> _regeneratingDays = {};

  /// Day index whose meal list is currently expanded (null = all collapsed)
  int? _expandedDayIndex;

  /// Rethink an entire day – same logic as in PlanPreviewScreen
  Future<void> _rethinkDay(MealPlan currentPlan, int dayIndex) async {
    final engine = ref.read(planningEngineProvider);
    if (engine == null) return;

    setState(() => _regeneratingDays.add(dayIndex));

    try {
      await Future.delayed(const Duration(milliseconds: 400));
      final constraints = ref.read(userConstraintsProvider);
      final oneDayConstraints = UserConstraints(
        planDurationDays: 1,
        budget: constraints.budget > 0
            ? (constraints.budget / constraints.planDurationDays)
            : 0,
        householdSize: constraints.householdSize,
        dietaryPreference: constraints.dietaryPreference,
        cuisinePreference: constraints.cuisinePreference,
        cuisineIndianRatio: constraints.cuisineIndianRatio,
        appliancesOwned: constraints.appliancesOwned,
        nutritionTarget: constraints.nutritionTarget,
        pantryItems: constraints.pantryItems,
      );

      final oneDayPlan = engine.generatePlan(
        constraints: oneDayConstraints,
        directive: RethinkDirective.moreVariety,
      );

      final newMeals =
          oneDayPlan.meals.map((m) => m.copyWith(dayIndex: dayIndex)).toList();
      final updatedMeals = [
        ...currentPlan.meals.where((m) => m.dayIndex != dayIndex),
        ...newMeals,
      ];
      final updatedPlan = currentPlan.copyWith(meals: updatedMeals);
      ref.read(activeMealPlanProvider.notifier).setPlan(updatedPlan);
    } finally {
      if (mounted) setState(() => _regeneratingDays.remove(dayIndex));
    }
  }

  void _openExtendPlanSheet(BuildContext context, MealPlan currentPlan) {
    ExtendPlanSheet.show(
      context,
      currentPlan: currentPlan,
      onExtend: (additionalDays) {
        final engine = ref.read(planningEngineProvider);
        final constraints = ref.read(userConstraintsProvider);
        if (engine == null) return;
        final oldDays = currentPlan.durationDays;
        ref.read(activeMealPlanProvider.notifier).extendPlan(
              additionalDays: additionalDays,
              engine: engine,
              constraints: constraints,
            );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Added $additionalDays days! Plan is now ${oldDays + additionalDays} days.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 3),
          ),
        );
      },
    );
  }

  void _acceptPlan(BuildContext context, MealPlan currentPlan) {
    // Plan is already stored in activeMealPlanProvider. Navigate to dashboard.
    ref.read(activeMealPlanProvider.notifier).setPlan(currentPlan);
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const DashboardScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentPlan = ref.watch(activeMealPlanProvider) ?? widget.plan;
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Confirm Your Plan',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back to Preview',
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _openExtendPlanSheet(context, currentPlan),
            icon: const Icon(Icons.more_time_rounded, size: 18),
            label: const Text('+ Days'),
            style: TextButton.styleFrom(
              foregroundColor: primaryColor,
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Progress header ──
          _buildProgressHeader(context, currentPlan),

          // ── Day list ──
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              itemCount: currentPlan.durationDays,
              itemBuilder: (context, dayIndex) =>
                  _buildDayCard(context, currentPlan, dayIndex),
            ),
          ),

          // ── Bottom accept bar ──
          _buildAcceptBar(context, currentPlan),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Progress Header
  // ─────────────────────────────────────────────
  Widget _buildProgressHeader(BuildContext context, MealPlan plan) {
    final totalMeals = plan.meals.length;
    final estCost = plan.totalEstimatedCost;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline_rounded,
                  size: 18, color: primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Review your ${plan.durationDays}-day plan before accepting.',
                  style: TextStyle(
                    fontSize: 13,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStat(Icons.restaurant_outlined, '$totalMeals meals',
                  primaryColor, textSecondary),
              const SizedBox(width: 16),
              _buildStat(Icons.currency_rupee_rounded,
                  '₹${estCost.toStringAsFixed(0)} est.', primaryColor, textSecondary),
              const SizedBox(width: 16),
              _buildStat(Icons.people_outline,
                  '${plan.householdSize} people', Colors.blueGrey, textSecondary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(IconData icon, String label, Color color, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Day Card
  // ─────────────────────────────────────────────
  Widget _buildDayCard(
      BuildContext context, MealPlan currentPlan, int dayIndex) {
    final dayMeals = currentPlan.mealsForDay(dayIndex);
    final dayDate = currentPlan.startDate.add(Duration(days: dayIndex));
    final weekdayName = DateFormat('EEEE').format(dayDate);
    final formattedDate = DateFormat('d MMM').format(dayDate);
    final isExpanded = _expandedDayIndex == dayIndex;
    final isRegenerating = _regeneratingDays.contains(dayIndex);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final headerBg = isDark
        ? (isExpanded ? AppTheme.primaryContainerDark : const Color(0xFF2A2826))
        : (isExpanded ? AppTheme.primaryContainer : Colors.grey.shade50);
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded ? primaryColor : borderColor,
          width: isExpanded ? 1.5 : 1,
        ),
        boxShadow: isExpanded
            ? [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            : [],
      ),
      child: Column(
        children: [
          // ── Day header ──
          InkWell(
            onTap: () => setState(() =>
                _expandedDayIndex = isExpanded ? null : dayIndex),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(15),
                  bottom: isExpanded ? Radius.zero : const Radius.circular(15),
                ),
                border: isExpanded
                    ? Border(bottom: BorderSide(color: borderColor))
                    : null,
              ),
              child: Row(
                children: [
                  // Day badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Day ${dayIndex + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          weekdayName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 11,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Collapsed mini-preview dots
                  if (!isExpanded) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: dayMeals.map((m) {
                        return Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _mealDotColor(m.mealType),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(width: 8),
                  ],

                  // Replace day button (visible when expanded)
                  if (isExpanded) ...[
                    GestureDetector(
                      onTap: isRegenerating
                          ? null
                          : () => _rethinkDay(currentPlan, dayIndex),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isRegenerating)
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: primaryColor),
                              )
                            else
                              Icon(Icons.refresh_rounded,
                                  size: 13, color: primaryColor),
                            const SizedBox(width: 4),
                            Text(
                              isRegenerating ? 'Regenerating…' : 'Replace Day',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  // Expand/collapse arrow
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: isExpanded ? primaryColor : textSecondary,
                  ),
                ],
              ),
            ),
          ),

          // ── Collapsed summary row (visible when not expanded) ──
          if (!isExpanded && !isRegenerating)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: dayMeals.map((meal) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _buildMiniMealChip(meal.mealType, meal.recipe.title, textPrimary),
                    ),
                  );
                }).toList(),
              ),
            ),

          // ── Expanded meal list with swap buttons ──
          if (isExpanded)
            isRegenerating
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: primaryColor),
                          const SizedBox(height: 10),
                          Text('Replacing day…',
                              style: TextStyle(color: primaryColor)),
                        ],
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                    child: Column(
                      children: dayMeals
                          .map((m) => _buildMealSwapRow(context, m))
                          .toList(),
                    ),
                  ),
        ],
      ),
    );
  }

  /// Small colored chip showing meal type + dish name (collapsed view)
  Widget _buildMiniMealChip(String mealType, String dishTitle, Color textPrimary) {
    final color = _mealDotColor(mealType);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mealType.substring(0, mealType.length.clamp(0, 5)).toUpperCase(),
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            dishTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  /// Full meal row with swap button (expanded view)
  Widget _buildMealSwapRow(BuildContext context, PlannedMeal meal) {
    final recipe = meal.recipe;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;

    Color slotColor;
    Color slotBg;
    IconData slotIcon;

    switch (meal.mealType) {
      case 'Breakfast':
        slotColor = isDark ? const Color(0xFFFFB74D) : Colors.orange.shade800;
        slotBg = isDark ? const Color(0xFF3E2700) : Colors.orange.shade50;
        slotIcon = Icons.wb_twilight_rounded;
        break;
      case 'Lunch':
        slotColor = isDark ? const Color(0xFF4DB6AC) : Colors.teal.shade800;
        slotBg = isDark ? const Color(0xFF002B27) : Colors.teal.shade50;
        slotIcon = Icons.light_mode_rounded;
        break;
      case 'Dinner':
        slotColor = isDark ? const Color(0xFF9FA8DA) : Colors.indigo.shade800;
        slotBg = isDark ? const Color(0xFF1A237E).withValues(alpha: 0.3) : Colors.indigo.shade50;
        slotIcon = Icons.nights_stay_rounded;
        break;
      case 'Snack':
      default:
        slotColor = isDark ? const Color(0xFFF48FB1) : Colors.pink.shade800;
        slotBg = isDark ? const Color(0xFF880E4F).withValues(alpha: 0.3) : Colors.pink.shade50;
        slotIcon = Icons.cookie_outlined;
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Meal type badge
          Container(
            width: 88,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: slotBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(slotIcon, size: 12, color: slotColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meal.mealType,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: slotColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Dish title & tags
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${recipe.cuisine} • ${recipe.totalTimeMin} min',
                  style: TextStyle(
                    fontSize: 10,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Swap button
          GestureDetector(
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => MealSwapSheet(
                mealId: meal.id,
                mealType: meal.mealType,
                currentRecipeId: meal.recipe.id,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: primaryContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swap_horiz_rounded,
                      size: 13, color: primaryColor),
                  const SizedBox(width: 4),
                  Text(
                    'Swap',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Accept Bar
  // ─────────────────────────────────────────────
  Widget _buildAcceptBar(BuildContext context, MealPlan currentPlan) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(top: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Happy with every dish? Tap Accept to lock in your plan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                // Back to preview
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text('Preview'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: BorderSide(color: borderColor),
                  ),
                ),
                const SizedBox(width: 12),

                // Accept
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _acceptPlan(context, currentPlan),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text(
                      'Accept Plan',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _mealDotColor(String type) {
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
