import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/models/user_constraints.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../cooking/presentation/cooking_mode_screen.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
import '../domain/planning_engine.dart';
import 'day_detail_sheet.dart';
import 'meal_swap_sheet.dart';
import 'plan_confirmation_screen.dart';
import 'rethink_modal.dart';
import 'extend_plan_sheet.dart';

class PlanPreviewScreen extends ConsumerStatefulWidget {
  final MealPlan plan;
  final bool isFromDashboard;
  final bool initialCalendarView;

  const PlanPreviewScreen({
    super.key,
    required this.plan,
    this.isFromDashboard = false,
    this.initialCalendarView = false,
  });

  @override
  ConsumerState<PlanPreviewScreen> createState() => _PlanPreviewScreenState();
}

class _PlanPreviewScreenState extends ConsumerState<PlanPreviewScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _dayKeys = {};

  late bool _isCalendarView;
  late DateTime _calendarMonth;
  late DateTime _selectedCalendarDate;

  /// Which day card is currently expanded for editing (null = none)
  int? _editingDayIndex;

  /// Which days are currently being regenerated
  final Set<int> _regeneratingDays = {};

  @override
  void initState() {
    super.initState();
    _isCalendarView = widget.initialCalendarView;
    final now = DateTime.now();
    _selectedCalendarDate = DateTime(now.year, now.month, now.day);
    _calendarMonth = DateTime(widget.plan.startDate.year, widget.plan.startDate.month, 1);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Scroll the list to a specific day's card.
  void _scrollToDay(int dayIndex) {
    final key = _dayKeys[dayIndex];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.0,
      );
    }
  }

  /// Rethink just one day: re-run the planner with duration=1, then replace
  /// those meals in the active plan.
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

      // Replace meals for dayIndex with the new day-0 meals
      final newMeals = oneDayPlan.meals.map((m) => m.copyWith(dayIndex: dayIndex)).toList();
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
                    'Added $additionalDays days! Plan extended to ${oldDays + additionalDays} days without losing previous meals.',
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
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToDay(oldDays);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allPlans = ref.watch(allMealPlansProvider);
    final datePlanMap = ref.watch(calendarDatePlanMapProvider);
    final currentPlan = ref.watch(activeMealPlanProvider) ?? widget.plan;
    final avgNut = currentPlan.averageDailyNutrition;

    // Pre-create keys for each day
    for (int i = 0; i < currentPlan.durationDays; i++) {
      _dayKeys.putIfAbsent(i, () => GlobalKey());
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isCalendarView ? 'Plan Calendar' : 'Menu Preview',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (!_isCalendarView)
            TextButton.icon(
              onPressed: () => _openExtendPlanSheet(context, currentPlan),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Days'),
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
                textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            )
          else
            TextButton.icon(
              onPressed: () {
                final covered = ref.read(allMealPlansProvider.notifier).allCoveredDates;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OnboardingScreen(blockedDates: covered),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New Plan'),
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
                textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          if (isFromDashboard)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              height: 38,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.castIronCard : const Color(0xFFEEEEEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTabPill(
                      label: 'Calendar View',
                      icon: Icons.calendar_month_rounded,
                      isSelected: _isCalendarView,
                      onTap: () => setState(() => _isCalendarView = true),
                      primaryColor: primaryColor,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildTabPill(
                      label: 'Menu List',
                      icon: Icons.format_list_bulleted_rounded,
                      isSelected: !_isCalendarView,
                      onTap: () => setState(() => _isCalendarView = false),
                      primaryColor: primaryColor,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isCalendarView
                ? _buildFullCalendarView(
                    context,
                    ref,
                    allPlans.isNotEmpty ? allPlans : [currentPlan],
                    datePlanMap,
                    isDark,
                    primaryColor,
                  )
                : CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      // ── Calendar strip ──
                      SliverToBoxAdapter(
                        child: _buildCalendarStrip(context, currentPlan),
                      ),

                      // ── Header summary ──
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                          child: _buildHeaderSummary(context, currentPlan, avgNut),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                          child: _buildSectionTitle(context, 'Your Week at a Glance'),
                        ),
                      ),

                      // ── Day cards ──
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, dayIndex) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              child: _buildDayPreviewCard(context, ref, currentPlan, dayIndex),
                            );
                          },
                          childCount: currentPlan.durationDays,
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ],
                  ),
          ),
          if (!_isCalendarView) _buildBottomActionBar(context, ref, currentPlan),
        ],
      ),
    );
  }

  Widget _buildTabPill({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required Color primaryColor,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppTheme.primaryDark : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? (isDark ? Colors.white : AppTheme.primary)
                  : (isDark ? Colors.white60 : Colors.black54),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? (isDark ? Colors.white : AppTheme.primary)
                    : (isDark ? Colors.white60 : Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return names[month - 1];
  }

  Widget _buildFullCalendarView(
    BuildContext context,
    WidgetRef ref,
    List<MealPlan> allPlans,
    Map<DateTime, MealPlan> datePlanMap,
    bool isDark,
    Color primaryColor,
  ) {
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstDayOfMonth = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final startWeekday = (firstDayOfMonth.weekday % 7); // Sun = 0 offset

    int scheduledDaysThisMonth = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final cDate = DateTime(_calendarMonth.year, _calendarMonth.month, d);
      if (datePlanMap.containsKey(cDate)) scheduledDaysThisMonth++;
    }

    final selectedPlan = datePlanMap[_selectedCalendarDate];
    final selectedDayMeals = selectedPlan != null
        ? selectedPlan.mealsForDay(
            _selectedCalendarDate
                .difference(DateTime(
                  selectedPlan.startDate.year,
                  selectedPlan.startDate.month,
                  selectedPlan.startDate.day,
                ))
                .inDays,
          )
        : <PlannedMeal>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        // Month Navigation Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // Navigation Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month - 1,
                          1,
                        );
                      });
                    },
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _calendarMonth = DateTime(now.year, now.month, 1);
                        _selectedCalendarDate = today;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Column(
                        children: [
                          Text(
                            '${_monthName(_calendarMonth.month)} ${_calendarMonth.year}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            '$scheduledDaysThisMonth days scheduled · ${allPlans.length} meal plan${allPlans.length == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 11,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month + 1,
                          1,
                        );
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Weekday Header Row
              Row(
                children: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: textSecondary.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),

              // Calendar Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 0.95,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: startWeekday + daysInMonth,
                itemBuilder: (context, idx) {
                  if (idx < startWeekday) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = idx - startWeekday + 1;
                  final cellDate = DateTime(
                    _calendarMonth.year,
                    _calendarMonth.month,
                    dayNum,
                  );
                  final isToday = cellDate.year == today.year &&
                      cellDate.month == today.month &&
                      cellDate.day == today.day;
                  final isSelected = cellDate.year == _selectedCalendarDate.year &&
                      cellDate.month == _selectedCalendarDate.month &&
                      cellDate.day == _selectedCalendarDate.day;
                  final hasPlan = datePlanMap.containsKey(cellDate);
                  final planForCell = datePlanMap[cellDate];
                  final dayMeals = planForCell != null
                      ? planForCell.mealsForDay(
                          cellDate
                              .difference(DateTime(
                                planForCell.startDate.year,
                                planForCell.startDate.month,
                                planForCell.startDate.day,
                              ))
                              .inDays,
                        )
                      : <PlannedMeal>[];

                  Color? bgColor;
                  Color textColor = textPrimary;
                  BoxBorder? border;

                  if (isSelected) {
                    bgColor = primaryColor;
                    textColor = Colors.white;
                  } else if (hasPlan) {
                    bgColor = isDark
                        ? AppTheme.corianderContainerDark
                        : AppTheme.corianderContainerLight;
                    textColor = isDark ? AppTheme.corianderLight : AppTheme.primaryDark;
                    if (isToday) {
                      border = Border.all(color: AppTheme.turmeric, width: 1.5);
                    }
                  } else if (isToday) {
                    border = Border.all(color: AppTheme.turmeric, width: 1.5);
                  }

                  return InkWell(
                    onTap: () {
                      setState(() => _selectedCalendarDate = cellDate);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(10),
                        border: border,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected || hasPlan || isToday
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (hasPlan && !isSelected) ...[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: dayMeals.take(3).map((m) {
                                Color dotCol = AppTheme.primary;
                                if (m.mealType == 'Breakfast') {
                                  dotCol = AppTheme.turmeric;
                                } else if (m.mealType == 'Lunch') {
                                  dotCol = AppTheme.coriander;
                                } else if (m.mealType == 'Dinner') {
                                  dotCol = const Color(0xFF2979FF);
                                }
                                return Container(
                                  width: 4,
                                  height: 4,
                                  margin: const EdgeInsets.symmetric(horizontal: 1),
                                  decoration: BoxDecoration(
                                    color: dotCol,
                                    shape: BoxShape.circle,
                                  ),
                                );
                              }).toList(),
                            ),
                          ] else if (isToday && !isSelected) ...[
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: AppTheme.turmeric,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Selected Date Panel Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              DateFormat('EEEE, d MMMM').format(_selectedCalendarDate),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            if (selectedPlan != null)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: BorderSide(color: AppTheme.chili.withValues(alpha: 0.5)),
                  foregroundColor: AppTheme.chili,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 14),
                label: const Text('Manage Day', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                onPressed: () {
                  DayDetailSheet.show(
                    context,
                    date: _selectedCalendarDate,
                    plan: selectedPlan,
                    meals: selectedDayMeals,
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Meals or Free Day Card
        if (selectedPlan != null && selectedDayMeals.isNotEmpty) ...[
          ...selectedDayMeals.map((meal) {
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

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: slotBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Icon(slotIcon, size: 20, color: slotColor),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: slotBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                meal.mealType,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: slotColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            AppTheme.buildDietBadge(
                              meal.recipe.dietType,
                              isDark: isDark,
                              fontSize: 10,
                              iconSize: 10,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${meal.nutrition.calories.round()} kcal',
                              style: TextStyle(fontSize: 11, color: textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          meal.recipe.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${meal.estimatedCost.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.outdoor_grill_outlined, size: 20),
                    tooltip: 'Cook Recipe',
                    color: primaryColor,
                    onPressed: () {
                      ref.read(activeCookingRecipeProvider.notifier).state = meal.recipe;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CookingModeScreen(recipe: meal.recipe),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  size: 44,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 12),
                Text(
                  'No Meals Planned for this Day',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Keep continuity by creating a meal plan starting on this date.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    final covered = ref.read(allMealPlansProvider.notifier).allCoveredDates;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OnboardingScreen(blockedDates: covered),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('Plan Starting ${DateFormat('d MMM').format(_selectedCalendarDate)}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  bool get isFromDashboard => widget.isFromDashboard;

  // ─────────────────────────────────────────────
  // Calendar Strip – taller chips with dish names
  // ─────────────────────────────────────────────
  Widget _buildCalendarStrip(BuildContext context, MealPlan currentPlan) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_outlined,
                  size: 15, color: primaryColor),
              const SizedBox(width: 6),
              Text(
                'Scheduled Days',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => _openExtendPlanSheet(context, currentPlan),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline_rounded,
                          size: 13, color: primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        'Extend Plan',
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
          const SizedBox(height: 10),
          SizedBox(
            height: 148,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: currentPlan.durationDays + 1,
              itemBuilder: (context, dayIndex) {
                if (dayIndex == currentPlan.durationDays) {
                  return GestureDetector(
                    onTap: () => _openExtendPlanSheet(context, currentPlan),
                    child: Container(
                      width: 88,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: primaryColor.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.add_rounded,
                                color: primaryColor, size: 24),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '+ Add Days',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Extend plan',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final dayDate =
                    currentPlan.startDate.add(Duration(days: dayIndex));
                final weekday = DateFormat('EEE').format(dayDate);
                final dayNum = DateFormat('d').format(dayDate);
                final month = DateFormat('MMM').format(dayDate);
                final dayMeals = currentPlan.mealsForDay(dayIndex);
                final isActive = _editingDayIndex == dayIndex;

                return GestureDetector(
                  onTap: () {
                    setState(() => _editingDayIndex = null);
                    _scrollToDay(dayIndex);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 88,
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: isActive ? primaryColor : surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isActive
                            ? primaryColor
                            : borderColor,
                        width: isActive ? 2 : 1,
                      ),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: primaryColor.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : [],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Date header row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  weekday.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: isActive
                                        ? Colors.white70
                                        : textSecondary,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                Text(
                                  dayNum,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: isActive
                                        ? Colors.white
                                        : textPrimary,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              month,
                              style: TextStyle(
                                fontSize: 9,
                                color: isActive
                                    ? Colors.white60
                                    : textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Divider
                        Container(
                          height: 1,
                          color: isActive
                              ? Colors.white.withValues(alpha: 0.25)
                              : borderColor,
                        ),
                        const SizedBox(height: 5),
                        // Dish name list
                        ...dayMeals.map((m) {
                          final dotColor = isActive
                              ? Colors.white.withValues(alpha: 0.8)
                              : _mealDotColor(m.mealType);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.only(right: 4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dotColor,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    m.recipe.title,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: isActive
                                          ? Colors.white
                                          : textPrimary,
                                      height: 1.1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _mealDotColor(String type) {
    switch (type) {
      case 'Breakfast': return Colors.orange.shade600;
      case 'Lunch': return Colors.teal.shade600;
      case 'Dinner': return Colors.indigo.shade600;
      default: return Colors.pink.shade600;
    }
  }

  // ─────────────────────────────────────────────
  // Header Summary
  // ─────────────────────────────────────────────
  // ─────────────────────────────────────────────
  // Header Summary
  // ─────────────────────────────────────────────
  Widget _buildHeaderSummary(
    BuildContext context,
    MealPlan currentPlan,
    NutritionInfo avgNut,
  ) {
    final estCost = currentPlan.totalEstimatedCost;
    final isWithinBudget = currentPlan.budget == 0 || estCost <= currentPlan.budget;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${currentPlan.durationDays}-DAY PLAN • ${currentPlan.householdSize} ${currentPlan.householdSize == 1 ? 'PERSON' : 'PEOPLE'}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: primaryColor,
                  ),
                ),
              ),
              if (currentPlan.budget > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isWithinBudget
                        ? (isDark ? const Color(0xFF1B3B1E) : Colors.green.shade50)
                        : (isDark ? const Color(0xFF3E1F1F) : Colors.red.shade50),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isWithinBudget ? 'Within Budget' : 'Over Budget',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isWithinBudget
                          ? (isDark ? AppTheme.primaryLight : Colors.green.shade800)
                          : (isDark ? const Color(0xFFFF8A80) : Colors.red.shade800),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your Personalized Menu',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Review each day below. Tap Edit Day to swap individual dishes or regenerate an entire day.',
            style: TextStyle(
              fontSize: 13,
              color: textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Total Meals',
                '${currentPlan.meals.length}',
                Icons.restaurant_outlined,
                primaryColor,
                textPrimary,
                textSecondary,
              ),
              _buildStatItem(
                'Est. Cost',
                '₹${estCost.toStringAsFixed(0)}',
                Icons.currency_rupee_rounded,
                primaryColor,
                textPrimary,
                textSecondary,
              ),
              _buildStatItem(
                'Avg Daily Cal',
                '${avgNut.calories.toStringAsFixed(0)} kcal',
                Icons.local_fire_department_outlined,
                Colors.deepOrange,
                textPrimary,
                textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;

    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: borderColor)),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Day Preview Card (with edit mode)
  // ─────────────────────────────────────────────
  Widget _buildDayPreviewCard(
    BuildContext context,
    WidgetRef ref,
    MealPlan currentPlan,
    int dayIndex,
  ) {
    final dayMeals = currentPlan.mealsForDay(dayIndex);
    final dayDate = currentPlan.startDate.add(Duration(days: dayIndex));
    final weekdayName = DateFormat('EEEE').format(dayDate);
    final formattedDate = DateFormat('d MMM').format(dayDate);
    final isEditing = _editingDayIndex == dayIndex;
    final isRegenerating = _regeneratingDays.contains(dayIndex);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final headerBg = isDark
        ? (isEditing ? AppTheme.primaryContainerDark : const Color(0xFF2A2826))
        : (isEditing ? AppTheme.primaryContainer : Colors.grey.shade50);
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Container(
      key: _dayKeys[dayIndex],
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isEditing ? primaryColor : borderColor,
          width: isEditing ? 1.5 : 1,
        ),
        boxShadow: isEditing
            ? [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    Text(
                      weekdayName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      ' • $formattedDate',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
                // Edit / Close toggle
                Row(
                  children: [
                    if (isEditing) ...[
                      // Rethink day button
                      GestureDetector(
                        onTap: isRegenerating
                            ? null
                            : () => _rethinkDay(currentPlan, dayIndex),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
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
                                'Rethink Day',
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
                    GestureDetector(
                      onTap: () => setState(() {
                        _editingDayIndex = isEditing ? null : dayIndex;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isEditing ? primaryColor : surfaceColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isEditing ? primaryColor : borderColor,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isEditing
                                  ? Icons.check_rounded
                                  : Icons.edit_outlined,
                              size: 13,
                              color: isEditing
                                  ? Colors.white
                                  : textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isEditing ? 'Done' : 'Edit Day',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isEditing
                                    ? Colors.white
                                    : textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Meal list
          if (isRegenerating)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: primaryColor),
                    const SizedBox(height: 10),
                    Text('Rethinking day...',
                        style: TextStyle(color: primaryColor)),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: dayMeals
                    .map((m) => _buildMealRow(context, m, isEditing))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMealRow(BuildContext context, PlannedMeal meal, bool isEditing) {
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
          // Meal slot badge
          Container(
            width: 90,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: slotBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(slotIcon, size: 13, color: slotColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meal.mealType,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: slotColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Dish title & tags
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    AppTheme.buildDietBadge(
                      recipe.dietType,
                      isDark: isDark,
                      fontSize: 10,
                      iconSize: 10,
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${recipe.cuisine} • ${recipe.totalTimeMin} min',
                      style: TextStyle(
                        fontSize: 11,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Swap button (only in edit mode)
          if (isEditing) ...[
            const SizedBox(width: 8),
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
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.swap_horiz_rounded,
                  size: 16,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Bottom Action Bar
  // ─────────────────────────────────────────────
  Widget _buildBottomActionBar(
    BuildContext context,
    WidgetRef ref,
    MealPlan currentPlan,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;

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
        child: Row(
          children: [
            // Rethink / Adjust Button
            OutlinedButton.icon(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const RethinkPlanModal(),
                );
              },
              icon: const Icon(Icons.tune_outlined, size: 18),
              label: const Text('Rethink'),
              style: OutlinedButton.styleFrom(
                foregroundColor: textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: BorderSide(color: borderColor),
              ),
            ),
            const SizedBox(width: 8),

            // Extend Plan Button
            OutlinedButton.icon(
              onPressed: () => _openExtendPlanSheet(context, currentPlan),
              icon: Icon(Icons.more_time_rounded,
                  size: 18,
                  color: isDark ? AppTheme.primaryLight : AppTheme.primary),
              label: Text(
                '+ Days',
                style: TextStyle(
                  color: isDark ? AppTheme.primaryLight : AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    isDark ? AppTheme.primaryLight : AppTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: BorderSide(
                  color: (isDark ? AppTheme.primaryLight : AppTheme.primary)
                      .withValues(alpha: 0.5),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Confirm / Proceed Button
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  if (isFromDashboard) {
                    Navigator.of(context).pop();
                  } else {
                    // Go to confirmation step before locking the plan
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        transitionDuration: const Duration(milliseconds: 400),
                        pageBuilder: (_, __, ___) =>
                            PlanConfirmationScreen(plan: currentPlan),
                        transitionsBuilder: (_, animation, __, child) {
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(1.0, 0.0),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOut,
                            )),
                            child: child,
                          );
                        },
                      ),
                    );
                  }
                },
                icon: Icon(
                  isFromDashboard
                      ? Icons.check_circle_outline
                      : Icons.arrow_forward_rounded,
                  size: 20,
                ),
                label: Text(
                  isFromDashboard ? 'Back to Dashboard' : 'Confirm Plan →',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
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
      ),
    );
  }
}
