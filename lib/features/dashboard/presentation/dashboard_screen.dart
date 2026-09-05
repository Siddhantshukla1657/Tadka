import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/models/recipe.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../cooking/presentation/cooking_mode_screen.dart';
import '../../grocery/presentation/grocery_screen.dart';
import '../../onboarding/presentation/onboarding_screen.dart';
import '../../planning/presentation/day_detail_sheet.dart';
import '../../planning/presentation/meal_swap_sheet.dart';
import '../../planning/presentation/my_plans_screen.dart';
import '../../planning/presentation/plan_preview_screen.dart';
import '../../planning/presentation/rethink_modal.dart';
import '../../recipes/presentation/meal_detail_screen.dart';
import '../../recipes/presentation/recipe_explorer_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedNavIndex = 0;
  int _selectedDayIndex = 0;
  bool _initializedDay = false;
  String? _selectedPlanId;
  String? _lastLoadedPlanId;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  bool _isCalendarToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  int? _findTodayIndexInPlan(MealPlan plan) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final planStart = DateTime(
      plan.startDate.year,
      plan.startDate.month,
      plan.startDate.day,
    );
    final diff = today.difference(planStart).inDays;
    if (diff >= 0 && diff < plan.durationDays) {
      return diff;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final allPlans = ref.watch(allMealPlansProvider);
    final fallbackPlan = ref.watch(activeMealPlanProvider);
    final activeCookingRecipe = ref.watch(activeCookingRecipeProvider);
    final groceryItems = ref.watch(groceryBasketProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Identify plan covering today (if any)
    MealPlan? planCoveringToday;
    for (final p in allPlans) {
      final start = DateTime(p.startDate.year, p.startDate.month, p.startDate.day);
      final end = start.add(Duration(days: p.durationDays - 1));
      if (!today.isBefore(start) && !today.isAfter(end)) {
        planCoveringToday = p;
        break;
      }
    }

    // Resolve which plan to show
    MealPlan? plan;
    if (_selectedPlanId != null) {
      plan = allPlans.where((p) => p.id == _selectedPlanId).firstOrNull;
    }
    // Default to plan covering today
    plan ??= planCoveringToday;
    // If no plan covers today, pick closest upcoming or first
    if (plan == null && allPlans.isNotEmpty) {
      final upcoming = allPlans.where((p) {
        final start = DateTime(p.startDate.year, p.startDate.month, p.startDate.day);
        return start.isAfter(today);
      }).toList()
        ..sort((a, b) => a.startDate.compareTo(b.startDate));
      plan = upcoming.isNotEmpty ? upcoming.first : allPlans.first;
    }
    plan ??= fallbackPlan;

    // Initialize or adjust selected day index when plan changes
    if (plan != null && (!_initializedDay || _lastLoadedPlanId != plan.id)) {
      final todayIdx = _findTodayIndexInPlan(plan);
      _selectedDayIndex = todayIdx ?? 0;
      _initializedDay = true;
      _lastLoadedPlanId = plan.id;
      _selectedPlanId = plan.id;
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(
        index: _selectedNavIndex,
        children: [
          _buildMealPlanTab(
            context,
            plan,
            activeCookingRecipe,
            isDark,
            allPlans: allPlans,
            planCoveringToday: planCoveringToday,
          ),
          const GroceryScreen(),
          const RecipeExplorerScreen(),
          const MyPlansScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedNavIndex,
        onDestinationSelected: (idx) => setState(() => _selectedNavIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: groceryItems.isNotEmpty,
              label: Text('${groceryItems.length}'),
              child: const Icon(Icons.shopping_basket_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: groceryItems.isNotEmpty,
              label: Text('${groceryItems.length}'),
              child: const Icon(Icons.shopping_basket),
            ),
            label: 'Basket',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Recipes',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Plans',
          ),
        ],
      ),
    );
  }

  Widget _buildMealPlanTab(
    BuildContext context,
    MealPlan? plan,
    Recipe? activeCookingRecipe,
    bool isDark, {
    List<MealPlan> allPlans = const [],
    MealPlan? planCoveringToday,
  }) {
    final theme = Theme.of(context);
    final surfaceColor = isDark ? AppTheme.castIronCard : AppTheme.riceCard;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        titleSpacing: 12,
        leadingWidth: 44,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 10, bottom: 10),
          child: Image.asset(
            'assets/logo_without_text.png',
            fit: BoxFit.contain,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _getGreeting(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodyFont(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textSecondary,
              ),
            ),
            Text(
              'Tadka CookPilot',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.displayFont(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          // Theme Toggle Button (Light ☀️ / Dark 🌙)
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark ? AppTheme.turmericLight : AppTheme.primary,
              size: 22,
            ),
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggleTheme();
            },
          ),
          // Interactive Month Calendar View Button
          if (plan != null || allPlans.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.calendar_month_outlined, size: 22),
              tooltip: 'Meal Plan Calendar',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PlanPreviewScreen(
                      plan: plan ?? allPlans.first,
                      isFromDashboard: true,
                      initialCalendarView: true,
                    ),
                  ),
                );
              },
            ),
          // More Options Menu (Rethink Plan, New Plan Constraints, All Plans)
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.more_vert_rounded, size: 22),
            tooltip: 'More options',
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (value) {
              if (value == 'rethink') {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const RethinkPlanModal(),
                );
              } else if (value == 'constraints') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                );
              } else if (value == 'plans') {
                setState(() => _selectedNavIndex = 3);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'rethink',
                child: Row(
                  children: [
                    Icon(Icons.psychology_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Rethink Plan'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'constraints',
                child: Row(
                  children: [
                    Icon(Icons.tune_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('New Plan Constraints'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'plans',
                child: Row(
                  children: [
                    Icon(Icons.collections_bookmark_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('All Plans & History'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: plan == null
          ? _buildEmptyState(isDark)
          : RefreshIndicator(
              color: AppTheme.primary,
              onRefresh: () async {
                // Live refresh reactive state
                await Future.delayed(const Duration(milliseconds: 300));
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                children: [
                  // Active Cooking Session Banner (if cooking in progress)
                  if (activeCookingRecipe != null) ...[
                    _buildActiveCookingBanner(activeCookingRecipe, isDark),
                    const SizedBox(height: 14),
                  ],

                  // Plan Switcher (if user has multiple meal plans)
                  if (allPlans.length > 1) ...[
                    _buildPlanSwitcher(allPlans, plan, isDark, surfaceColor, borderColor),
                    const SizedBox(height: 14),
                  ],

                  // Budget Ring Hero Card
                  _buildBudgetRingCard(plan, isDark, surfaceColor, borderColor),
                  const SizedBox(height: 16),

                  // Day Selector / Quick Switcher
                  _buildDaySelector(plan, isDark, surfaceColor, borderColor),
                  const SizedBox(height: 16),

                  // Today's Meals Section Header
                  _buildMealsSectionHeader(
                    plan,
                    isDark,
                    textPrimary,
                    textSecondary,
                    planCoveringToday: planCoveringToday,
                  ),
                  const SizedBox(height: 12),

                  // Meals for the selected day (with direct 'Cook' action)
                  ...(() {
                    final dayMeals = plan.mealsForDay(_selectedDayIndex);
                    if (dayMeals.isEmpty) {
                      return [
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.restaurant_outlined, size: 40, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              Text(
                                'No meals planned for Day ${_selectedDayIndex + 1}',
                                style: AppTheme.bodyFont(fontSize: 15, color: textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ];
                    }
                    return dayMeals
                        .map((meal) => _buildMealCard(meal, plan, isDark, surfaceColor, borderColor))
                        .toList();
                  })(),

                  const SizedBox(height: 8),

                  // Daily Nutrition Summary Strip
                  _buildDailyNutritionStrip(plan, isDark, surfaceColor, borderColor),
                  const SizedBox(height: 14),

                  // Grocery Quick Link Tile
                  _buildGroceryShortcutTile(plan, isDark, surfaceColor, borderColor),
                ],
              ),
            ),
    );
  }

  // ----------------------------------------------------
  // Budget Ring Widget (from docs/new_design concept)
  // ----------------------------------------------------
  Widget _buildBudgetRingCard(
    MealPlan plan,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
  ) {
    final pricing = ref.watch(pricingEngineProvider);
    final spent = plan.meals.fold(
      0.0,
      (sum, m) => sum + pricing.calculateMealCost(
        recipe: m.recipe,
        servings: m.servings,
        customQuantities: m.customQuantities,
      ),
    );
    final budget = plan.budget;
    final ratio = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = spent > budget;
    final percentage = budget > 0 ? (spent / budget * 100).round() : 0;

    // Color logic from design doc:
    // On-track: Flame or Coriander, Over: Chili
    final ringColor = isOverBudget
        ? AppTheme.chili
        : (ratio < 0.85 ? AppTheme.coriander : AppTheme.primary);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          // Circular Progress Indicator Ring
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                    backgroundColor: isDark
                        ? const Color(0xFF33302C)
                        : const Color(0xFFEBE6DC),
                    valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$percentage%',
                      style: AppTheme.displayFont(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                      ),
                    ),
                    Text(
                      'used',
                      style: AppTheme.bodyFont(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),

          // Budget Details Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${plan.durationDays}-DAY BUDGET',
                      style: AppTheme.bodyFont(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isOverBudget
                            ? (isDark ? AppTheme.chiliContainerDark : AppTheme.chiliContainerLight)
                            : (isDark ? AppTheme.corianderContainerDark : AppTheme.corianderContainerLight),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isOverBudget
                            ? '+₹${(spent - budget).toStringAsFixed(0)} Over'
                            : '₹${(budget - spent).toStringAsFixed(0)} Left',
                        style: AppTheme.monoFont(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isOverBudget ? AppTheme.chili : AppTheme.coriander,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '₹${spent.toStringAsFixed(0)}',
                      style: AppTheme.displayFont(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: isOverBudget
                            ? AppTheme.chili
                            : (isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ' / ₹${budget.toStringAsFixed(0)}',
                      style: AppTheme.monoFont(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${plan.householdSize} people · ₹${(spent / (plan.householdSize * plan.durationDays)).toStringAsFixed(0)} / person / day',
                  style: AppTheme.bodyFont(
                    fontSize: 12,
                    color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------
  // Plan Switcher Pill Strip (Multi-Plan Support)
  // ----------------------------------------------------
  Widget _buildPlanSwitcher(
    List<MealPlan> allPlans,
    MealPlan currentPlan,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateFormat = DateFormat('d MMM');

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: allPlans.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final p = allPlans[idx];
          final isSelected = p.id == currentPlan.id;
          final start = DateTime(p.startDate.year, p.startDate.month, p.startDate.day);
          final end = start.add(Duration(days: p.durationDays - 1));
          final coversToday = !today.isBefore(start) && !today.isAfter(end);
          final isUpcoming = start.isAfter(today);

          final badgeText = coversToday ? 'TODAY' : (isUpcoming ? 'UPCOMING' : 'PAST');
          final badgeBg = coversToday
              ? (isDark ? AppTheme.corianderContainerDark : AppTheme.corianderContainerLight)
              : (isUpcoming
                  ? (isDark ? AppTheme.turmericContainerDark : AppTheme.turmericContainerLight)
                  : Colors.grey.withValues(alpha: 0.15));
          final badgeColor = coversToday
              ? AppTheme.coriander
              : (isUpcoming ? AppTheme.turmeric : Colors.grey);

          return InkWell(
            onTap: () {
              setState(() {
                _selectedPlanId = p.id;
                _selectedDayIndex = _findTodayIndexInPlan(p) ?? 0;
                _lastLoadedPlanId = p.id;
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark ? AppTheme.castIronCard : Colors.white)
                    : (isDark ? AppTheme.castIron : surfaceColor),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? (isDark ? AppTheme.primaryLight : AppTheme.primary)
                      : borderColor,
                  width: isSelected ? 1.8 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${dateFormat.format(start)} – ${dateFormat.format(end)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? (isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight)
                          : (isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ----------------------------------------------------
  // Day Selector Pills
  // ----------------------------------------------------
  Widget _buildDaySelector(
    MealPlan plan,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
  ) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: plan.durationDays,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, idx) {
          final isSelected = _selectedDayIndex == idx;
          final dayDate = plan.startDate.add(Duration(days: idx));
          final isToday = _isCalendarToday(dayDate);
          final dateLabel = DateFormat('d MMM').format(dayDate);

          final hasMeals = plan.mealsForDay(idx).isNotEmpty;

          return InkWell(
            onTap: () {
              if (_selectedDayIndex == idx && hasMeals) {
                // Tapping active selected day opens day details & delete sheet
                DayDetailSheet.show(
                  context,
                  date: dayDate,
                  plan: plan,
                  meals: plan.mealsForDay(idx),
                );
              } else {
                setState(() => _selectedDayIndex = idx);
              }
            },
            onLongPress: hasMeals
                ? () => DayDetailSheet.show(
                      context,
                      date: dayDate,
                      plan: plan,
                      meals: plan.mealsForDay(idx),
                    )
                : null,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark ? AppTheme.primaryLight : AppTheme.primary)
                    : (isDark ? AppTheme.castIronCard : surfaceColor),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? (isDark ? AppTheme.primaryLight : AppTheme.primary)
                      : (isToday ? AppTheme.turmeric : borderColor),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasMeals) ...[
                        Icon(
                          Icons.lock_rounded,
                          size: 10,
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.85)
                              : (isDark ? AppTheme.primaryLight : AppTheme.primary),
                        ),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        isToday ? 'Today' : 'Day ${idx + 1}',
                        style: AppTheme.bodyFont(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight),
                        ),
                      ),
                      if (isToday && !isSelected) ...[
                        const SizedBox(width: 4),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppTheme.turmeric,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    dateLabel,
                    style: AppTheme.monoFont(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.8)
                          : (isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ----------------------------------------------------
  // Section Header: "What to Make Today" / Selected Day
  // ----------------------------------------------------
  Widget _buildMealsSectionHeader(
    MealPlan plan,
    bool isDark,
    Color textPrimary,
    Color textSecondary, {
    MealPlan? planCoveringToday,
  }) {
    final todayIndex = _findTodayIndexInPlan(plan);
    final dayDate = plan.startDate.add(Duration(days: _selectedDayIndex));
    final isViewingToday = _isCalendarToday(dayDate);
    final formattedDate = DateFormat('EEEE, MMM d').format(dayDate);
    final isUpcoming = dayDate.isAfter(DateTime.now());

    String sectionTitle;
    String? badgeLabel;
    Color? badgeColor;
    Color? badgeBg;

    if (isViewingToday) {
      sectionTitle = 'WHAT TO MAKE TODAY';
      badgeLabel = 'ACTIVE';
      badgeColor = AppTheme.turmeric;
      badgeBg = isDark ? AppTheme.turmericContainerDark : AppTheme.turmericContainerLight;
    } else {
      sectionTitle = 'DAY ${_selectedDayIndex + 1} MEALS';
      if (isUpcoming) {
        badgeLabel = 'UPCOMING';
        badgeColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
        badgeBg = isDark ? AppTheme.corianderContainerDark : AppTheme.corianderContainerLight;
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  sectionTitle,
                  style: AppTheme.bodyFont(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: isViewingToday
                        ? (isDark ? AppTheme.turmericLight : AppTheme.turmericDark)
                        : textSecondary,
                  ),
                ),
                if (badgeLabel != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeLabel,
                      style: AppTheme.bodyFont(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              formattedDate,
              style: AppTheme.displayFont(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isViewingToday) ...[
              if (todayIndex != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(Icons.today_rounded, size: 16, color: isDark ? AppTheme.primaryLight : AppTheme.primary),
                  label: Text(
                    'Jump to Today',
                    style: AppTheme.bodyFont(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? AppTheme.primaryLight : AppTheme.primary),
                  ),
                  onPressed: () => setState(() => _selectedDayIndex = todayIndex),
                )
              else if (planCoveringToday != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(Icons.today_rounded, size: 16, color: isDark ? AppTheme.primaryLight : AppTheme.primary),
                  label: Text(
                    'Go to Today\'s Plan',
                    style: AppTheme.bodyFont(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? AppTheme.primaryLight : AppTheme.primary),
                  ),
                  onPressed: () => setState(() {
                    _selectedPlanId = planCoveringToday.id;
                    _selectedDayIndex = _findTodayIndexInPlan(planCoveringToday) ?? 0;
                    _lastLoadedPlanId = planCoveringToday.id;
                  }),
                ),
            ] else
              Text(
                '${plan.mealsForDay(_selectedDayIndex).length} dishes',
                style: AppTheme.bodyFont(fontSize: 12, color: textSecondary),
              ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.info_outline_rounded, size: 18),
              tooltip: 'Day details & delete',
              visualDensity: VisualDensity.compact,
              color: textSecondary,
              onPressed: () {
                DayDetailSheet.show(
                  context,
                  date: dayDate,
                  plan: plan,
                  meals: plan.mealsForDay(_selectedDayIndex),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  // ----------------------------------------------------
  // Meal Card with Direct "Cook Now" Action
  // ----------------------------------------------------
  Widget _buildMealCard(
    PlannedMeal meal,
    MealPlan plan,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
  ) {
    final recipe = meal.recipe;
    final pricing = ref.watch(pricingEngineProvider);
    final nutritionEngine = ref.watch(nutritionEngineProvider);

    final cost = pricing.calculateMealCost(
      recipe: recipe,
      servings: meal.servings,
      customQuantities: meal.customQuantities,
    );
    final nutrition = nutritionEngine.calculateMealNutrition(
      recipe: recipe,
      servings: meal.servings,
      customQuantities: meal.customQuantities,
    );

    // Meal type badge styling
    Color mealTypeBg;
    Color mealTypeFg;
    switch (meal.mealType.toLowerCase()) {
      case 'breakfast':
        mealTypeBg = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;
        mealTypeFg = isDark ? AppTheme.primaryLight : AppTheme.primary;
        break;
      case 'lunch':
        mealTypeBg = isDark ? AppTheme.turmericContainerDark : AppTheme.turmericContainerLight;
        mealTypeFg = isDark ? AppTheme.turmericLight : AppTheme.turmericDark;
        break;
      case 'dinner':
        mealTypeBg = isDark ? AppTheme.corianderContainerDark : AppTheme.corianderContainerLight;
        mealTypeFg = isDark ? AppTheme.corianderLight : AppTheme.corianderDark;
        break;
      default:
        mealTypeBg = isDark ? const Color(0xFF2E2C2A) : const Color(0xFFEDE8DF);
        mealTypeFg = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MealDetailScreen(mealId: meal.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Badges & Time/Cost
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: mealTypeBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          meal.mealType.toUpperCase(),
                          style: AppTheme.bodyFont(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: mealTypeFg,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.dietBgColor(recipe.dietType),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppTheme.dietIcon(recipe.dietType),
                              size: 11,
                              color: AppTheme.dietColor(recipe.dietType),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              recipe.dietType,
                              style: AppTheme.bodyFont(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.dietColor(recipe.dietType),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 13,
                        color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${recipe.totalTimeMin}m',
                        style: AppTheme.monoFont(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '₹${cost.toStringAsFixed(0)}',
                        style: AppTheme.monoFont(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark ? AppTheme.primaryLight : AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Row 2: Recipe Title
              Text(
                recipe.title,
                style: AppTheme.displayFont(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                ),
              ),
              if (recipe.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  recipe.description,
                  style: AppTheme.bodyFont(
                    fontSize: 13,
                    color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),

              // Row 3: Nutrition metrics + Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${meal.servings} serv · ${nutrition.calories.toStringAsFixed(0)} kcal · ${nutrition.protein.toStringAsFixed(0)}g P',
                    style: AppTheme.monoFont(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                    ),
                  ),

                  // Actions: Swap & Direct Cook
                  Row(
                    children: [
                      // Quick Swap
                      IconButton(
                        icon: const Icon(Icons.swap_horiz_rounded, size: 20),
                        tooltip: 'Swap this dish',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => MealSwapSheet(
                              mealId: meal.id,
                              mealType: meal.mealType,
                              currentRecipeId: recipe.id,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 4),

                      // Direct "Cook" Action Button (Launches Cooking Mode)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: const Size(80, 34),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.restaurant_rounded, size: 14),
                        label: Text(
                          'Cook',
                          style: AppTheme.bodyFont(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        onPressed: () {
                          ref.read(activeCookingRecipeProvider.notifier).state = recipe;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CookingModeScreen(recipe: recipe),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // Full-Width Daily Nutrition Summary Strip
  // ----------------------------------------------------
  Widget _buildDailyNutritionStrip(
    MealPlan plan,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
  ) {
    final dayMeals = plan.mealsForDay(_selectedDayIndex);
    final nutritionEngine = ref.watch(nutritionEngineProvider);

    NutritionInfo calcNutrition(PlannedMeal m) => nutritionEngine.calculateMealNutrition(
          recipe: m.recipe,
          servings: m.servings,
          customQuantities: m.customQuantities,
        );

    final totalCals = dayMeals.fold(0.0, (s, m) => s + calcNutrition(m).calories);
    final totalProt = dayMeals.fold(0.0, (s, m) => s + calcNutrition(m).protein);
    final totalCarbs = dayMeals.fold(0.0, (s, m) => s + calcNutrition(m).carbs);
    final totalFat = dayMeals.fold(0.0, (s, m) => s + calcNutrition(m).fat);
    final totalFiber = dayMeals.fold(0.0, (s, m) => s + calcNutrition(m).fiber);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DAILY NUTRITION',
                style: AppTheme.bodyFont(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                ),
              ),
              Text(
                '${totalCals.toStringAsFixed(0)} kcal',
                style: AppTheme.monoFont(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNutrientCol('Protein', '${totalProt.toStringAsFixed(0)}g', AppTheme.proteinColor, isDark),
              _buildNutrientCol('Carbs', '${totalCarbs.toStringAsFixed(0)}g', AppTheme.carbColor, isDark),
              _buildNutrientCol('Fat', '${totalFat.toStringAsFixed(0)}g', AppTheme.fatColor, isDark),
              _buildNutrientCol('Fiber', '${totalFiber.toStringAsFixed(0)}g', AppTheme.fiberColor, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientCol(String label, String value, Color color, bool isDark) {
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.monoFont(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTheme.bodyFont(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  // ----------------------------------------------------
  // Grocery Shortcut Card
  // ----------------------------------------------------
  Widget _buildGroceryShortcutTile(
    MealPlan plan,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
  ) {
    final groceryItems = ref.watch(groceryBasketProvider);
    final totalCost = groceryItems.fold(0.0, (sum, item) => sum + item.estimatedCost);
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;

    return InkWell(
      onTap: () => setState(() => _selectedNavIndex = 1),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.shopping_basket_outlined, color: primaryColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GROCERY BASKET',
                    style: AppTheme.bodyFont(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                    ),
                  ),
                  Text(
                    '${groceryItems.length} items to buy · ₹${totalCost.toStringAsFixed(0)}',
                    style: AppTheme.bodyFont(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: primaryColor),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // Active Cooking Session Banner
  // ----------------------------------------------------
  Widget _buildActiveCookingBanner(dynamic recipe, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.turmericContainerDark : AppTheme.turmericContainerLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppTheme.turmeric : AppTheme.turmericLight,
        ),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppTheme.turmeric,
            foregroundColor: Colors.white,
            radius: 18,
            child: Icon(Icons.outdoor_grill_outlined, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COOKING IN PROGRESS',
                  style: AppTheme.bodyFont(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: isDark ? AppTheme.turmericLight : AppTheme.turmericDark,
                  ),
                ),
                Text(
                  recipe.title,
                  style: AppTheme.bodyFont(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.turmeric,
              foregroundColor: Colors.white,
              minimumSize: const Size(80, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CookingModeScreen(recipe: recipe),
                ),
              );
            },
            child: Text(
              'Resume',
              style: AppTheme.bodyFont(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------
  // Empty State (Preserves Untouched Logo)
  // ----------------------------------------------------
  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Logo completely intact
            Image.asset('assets/logo_with_text.png', width: 220),
            const SizedBox(height: 24),
            Text(
              'No Active Meal Plan',
              style: AppTheme.displayFont(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Set your budget, diet, appliances, and pantry to generate your custom meal plan.',
              textAlign: TextAlign.center,
              style: AppTheme.bodyFont(
                color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                );
              },
              child: const Text('Create New Meal Plan'),
            ),
          ],
        ),
      ),
    );
  }
}
