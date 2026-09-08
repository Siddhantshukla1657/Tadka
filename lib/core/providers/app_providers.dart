import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/grocery_item.dart';
import '../models/ingredient.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/user_constraints.dart';
import '../../features/cooking/domain/cooking_timer_engine.dart';
import '../../features/grocery/domain/grocery_aggregator.dart';
import '../../features/nutrition/domain/nutrition_engine.dart';
import '../../features/planning/domain/planning_engine.dart';
import '../../features/pricing/domain/pricing_engine.dart';

// --- Database & Seed Data Providers ---

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper.instance;
});

final ingredientsProvider = FutureProvider<List<Ingredient>>((ref) async {
  final db = ref.watch(databaseHelperProvider);
  return db.getAllIngredients();
});

final ingredientMapProvider = Provider<Map<String, Ingredient>>((ref) {
  final asyncVal = ref.watch(ingredientsProvider);
  return asyncVal.maybeWhen(
    data: (list) => {for (var item in list) item.id: item},
    orElse: () => {},
  );
});

final recipesProvider = FutureProvider<List<Recipe>>((ref) async {
  final db = ref.watch(databaseHelperProvider);
  return db.getAllRecipes();
});

// --- User Settings & Preferences ---

class UserConstraintsNotifier extends StateNotifier<UserConstraints> {
  UserConstraintsNotifier() : super(const UserConstraints());

  void updateConstraints(UserConstraints constraints) {
    state = constraints;
  }

  void setDuration(int days) {
    state = state.copyWith(planDurationDays: days);
  }

  void setBudget(double budget) {
    state = state.copyWith(budget: budget);
  }

  void setHouseholdSize(int size) {
    state = state.copyWith(householdSize: size);
  }

  void setDietaryPreference(String diet) {
    state = state.copyWith(dietaryPreference: diet);
  }

  void setCuisineRatio(double ratio) {
    state = state.copyWith(cuisineIndianRatio: ratio);
  }

  void toggleAppliance(String appliance) {
    final list = List<String>.from(state.appliancesOwned);
    if (list.contains(appliance)) {
      list.remove(appliance);
    } else {
      list.add(appliance);
    }
    state = state.copyWith(appliancesOwned: list);
  }

  void setNutritionTarget(String target) {
    state = state.copyWith(nutritionTarget: target);
  }

  void togglePantryItem(String ingredientId, double qty) {
    final map = Map<String, double>.from(state.pantryItems);
    if (map.containsKey(ingredientId)) {
      map.remove(ingredientId);
    } else {
      map[ingredientId] = qty;
    }
    state = state.copyWith(pantryItems: map);
  }
}

final userConstraintsProvider =
    StateNotifierProvider<UserConstraintsNotifier, UserConstraints>((ref) {
  return UserConstraintsNotifier();
});

// --- Price Overrides State ---

class PriceOverridesNotifier extends StateNotifier<Map<String, double>> {
  final DatabaseHelper db;

  PriceOverridesNotifier(this.db) : super({}) {
    _load();
  }

  Future<void> _load() async {
    state = await db.getUserPriceOverrides();
  }

  Future<void> setOverride(String ingredientId, double price) async {
    await db.setUserPriceOverride(ingredientId, price);
    state = {...state, ingredientId: price};
  }
}

final priceOverridesProvider =
    StateNotifierProvider<PriceOverridesNotifier, Map<String, double>>((ref) {
  final db = ref.watch(databaseHelperProvider);
  return PriceOverridesNotifier(db);
});

// --- Engines ---

final pricingEngineProvider = Provider<PricingEngine>((ref) {
  final ingMap = ref.watch(ingredientMapProvider);
  final overrides = ref.watch(priceOverridesProvider);
  return PricingEngine(ingredientMap: ingMap, userOverrides: overrides);
});

final nutritionEngineProvider = Provider<NutritionEngine>((ref) {
  final ingMap = ref.watch(ingredientMapProvider);
  return NutritionEngine(ingMap);
});

final planningEngineProvider = Provider<PlanningEngine?>((ref) {
  final recipesAsync = ref.watch(recipesProvider);
  final ingMap = ref.watch(ingredientMapProvider);
  final pricing = ref.watch(pricingEngineProvider);
  final nutrition = ref.watch(nutritionEngineProvider);

  if (ingMap.isEmpty) return null;

  return recipesAsync.maybeWhen(
    data: (recipes) => PlanningEngine(
      allRecipes: recipes,
      ingredientMap: ingMap,
      nutritionEngine: nutrition,
      pricingEngine: pricing,
    ),
    orElse: () => null,
  );
});

// ─── All Meal Plans (multi-plan) ──────────────────────────────────────────────

/// Deserialization helper — reconstruct MealPlan from a raw JSON map.
MealPlan _decodePlan(
  Map<String, dynamic> data,
  Map<String, Recipe> recipeMap,
  PricingEngine pricing,
  NutritionEngine nutrition,
) {
  final mealsJson = data['meals'] as List<dynamic>;
  final meals = mealsJson.map((m) {
    final recId = m['recipe_id'] as String;
    final rec = recipeMap[recId];
    if (rec == null) return null;

    final customQty = (m['custom_qty'] as Map<String, dynamic>?)?.map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        ) ??
        {};

    final serv = m['servings'] as int;

    return PlannedMeal(
      id: m['id'] as String,
      dayIndex: m['day_index'] as int,
      mealType: m['meal_type'] as String,
      recipe: rec,
      servings: serv,
      customQuantities: customQty,
      estimatedCost: (m['estimated_cost'] as num? ?? 0.0).toDouble(),
      nutrition: nutrition.calculateMealNutrition(
        recipe: rec,
        servings: serv,
        customQuantities: customQty,
      ),
    );
  }).whereType<PlannedMeal>().toList();

  return MealPlan(
    id: data['id'] as String,
    startDate: DateTime.parse(data['start_date'] as String),
    durationDays: data['duration_days'] as int,
    budget: (data['budget'] as num).toDouble(),
    householdSize: data['household_size'] as int,
    meals: meals,
  );
}

/// Serialise a MealPlan to a raw JSON map for persistence.
Map<String, dynamic> _encodePlan(MealPlan plan) {
  return {
    'id': plan.id,
    'start_date': plan.startDate.toIso8601String(),
    'duration_days': plan.durationDays,
    'budget': plan.budget,
    'household_size': plan.householdSize,
    'created_at': DateTime.now().toIso8601String(),
    'meals': plan.meals
        .map((m) => {
              'id': m.id,
              'day_index': m.dayIndex,
              'meal_type': m.mealType,
              'recipe_id': m.recipe.id,
              'servings': m.servings,
              'custom_qty': m.customQuantities,
              'estimated_cost': m.estimatedCost,
            })
        .toList(),
  };
}

class AllMealPlansNotifier extends StateNotifier<List<MealPlan>> {
  final DatabaseHelper db;
  final Ref ref;

  /// Completes once the initial DB load has finished (success or error).
  /// Await this before reading state at startup so data is never missed.
  late final Future<void> loadFuture;

  AllMealPlansNotifier(this.db, this.ref) : super([]) {
    loadFuture = _load();
  }

  Future<void> _load() async {
    try {
      final rawPlans = await db.loadAllMealPlans();
      if (rawPlans.isEmpty) {
        // Try legacy single-plan migration
        await _migrateLegacy();
        return;
      }

      final recipes = await ref.read(recipesProvider.future);
      final ingredients = await ref.read(ingredientsProvider.future);
      final ingMap = {for (var i in ingredients) i.id: i};
      final overrides = await db.getUserPriceOverrides();
      final pricing = PricingEngine(ingredientMap: ingMap, userOverrides: overrides);
      final nutrition = NutritionEngine(ingMap);
      final recipeMap = {for (var r in recipes) r.id: r};

      final plans = rawPlans
          .map((data) {
            try {
              return _decodePlan(data, recipeMap, pricing, nutrition);
            } catch (_) {
              return null;
            }
          })
          .whereType<MealPlan>()
          .toList();

      // Preserve any plans added in memory while load was in-flight
      for (final inMem in state) {
        if (!plans.any((p) => p.id == inMem.id)) {
          plans.add(inMem);
        }
      }
      // Sort by start date
      plans.sort((a, b) => a.startDate.compareTo(b.startDate));
      state = plans;
    } catch (e) {
      debugPrint('Error loading meal plans: $e');
    }
  }

  /// Migrate from legacy single-plan SharedPreferences storage.
  Future<void> _migrateLegacy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString('stored_meal_plan');
      if (legacy == null || legacy.isEmpty) return;

      final data = jsonDecode(legacy) as Map<String, dynamic>;
      final recipes = await ref.read(recipesProvider.future);
      final ingredients = await ref.read(ingredientsProvider.future);
      final ingMap = {for (var i in ingredients) i.id: i};
      final overrides = await db.getUserPriceOverrides();
      final pricing = PricingEngine(ingredientMap: ingMap, userOverrides: overrides);
      final nutrition = NutritionEngine(ingMap);
      final recipeMap = {for (var r in recipes) r.id: r};

      final plan = _decodePlan(data, recipeMap, pricing, nutrition);
      state = [plan];
      await _persist();
    } catch (e) {
      debugPrint('Legacy migration error: $e');
    }
  }

  Future<void> _persist() async {
    final encoded = state.map(_encodePlan).toList();
    await db.saveMealPlans(encoded);
  }

  /// Add a new plan. Dates already covered by an existing plan are overwritten
  /// (days removed from the old plan). If the old plan becomes empty, it is deleted.
  void addOrMergePlan(MealPlan newPlan) {
    final newDates = _planDates(newPlan).toSet();

    final updatedPlans = <MealPlan>[];
    for (final existing in state) {
      if (existing.id == newPlan.id) continue; // Replace same-id plan entirely

      // Remove meals in existing plan that fall on dates covered by newPlan
      final filteredMeals = existing.meals.where((m) {
        final mealDate = existing.startDate.add(Duration(days: m.dayIndex));
        final mealDay = DateTime(mealDate.year, mealDate.month, mealDate.day);
        return !newDates.contains(mealDay);
      }).toList();

      if (filteredMeals.isEmpty) continue; // Plan fully overwritten — drop it

      // Recalculate durationDays to reflect remaining meals
      final maxDay = filteredMeals.map((m) => m.dayIndex).reduce((a, b) => a > b ? a : b);
      updatedPlans.add(existing.copyWith(
        meals: filteredMeals,
        durationDays: maxDay + 1,
      ));
    }

    updatedPlans.add(newPlan);
    updatedPlans.sort((a, b) => a.startDate.compareTo(b.startDate));
    state = updatedPlans;
    _persist();
  }

  /// Update an existing plan in-place (used by swap, rethink, extend, etc.)
  void setPlan(MealPlan plan) {
    final idx = state.indexWhere((p) => p.id == plan.id);
    if (idx >= 0) {
      final updated = List<MealPlan>.from(state);
      updated[idx] = plan;
      state = updated;
    } else {
      state = [...state, plan];
    }
    _persist();
  }

  void deletePlan(String planId) {
    state = state.where((p) => p.id != planId).toList();
    _persist();
  }

  /// Add a recipe directly to a specific date and meal slot.
  /// - If a plan already covers [date]: inserts the recipe as a new meal
  ///   (or replaces [replaceMealId] if provided for a swap).
  /// - If no plan covers [date]: creates a new 1-day plan for that date.
  Future<void> addRecipeToSlot({
    required Recipe recipe,
    required DateTime date,
    required String mealType,
    String? replaceMealId,
  }) async {
    const uuid = Uuid();
    final targetDay = DateTime(date.year, date.month, date.day);

    final pricing = ref.read(pricingEngineProvider);
    final nutrition = ref.read(nutritionEngineProvider);
    final constraints = ref.read(userConstraintsProvider);
    final servings = constraints.householdSize.clamp(1, 99);

    final cost = pricing.calculateMealCost(recipe: recipe, servings: servings);
    final nut = nutrition.calculateMealNutrition(recipe: recipe, servings: servings);

    // Find any plan that covers targetDay
    final planIdx = state.indexWhere((p) {
      final start = DateTime(p.startDate.year, p.startDate.month, p.startDate.day);
      final end = start.add(Duration(days: p.durationDays - 1));
      return !targetDay.isBefore(start) && !targetDay.isAfter(end);
    });

    if (planIdx >= 0) {
      // Plan exists — insert or swap
      final plan = state[planIdx];
      final planStart = DateTime(
          plan.startDate.year, plan.startDate.month, plan.startDate.day);
      final dayIndex = targetDay.difference(planStart).inDays;

      final newMeal = PlannedMeal(
        id: uuid.v4(),
        dayIndex: dayIndex,
        mealType: mealType,
        recipe: recipe,
        servings: servings,
        estimatedCost: cost,
        nutrition: nut,
      );

      final updatedMeals = replaceMealId != null
          ? plan.meals
              .map((m) => m.id == replaceMealId
                  ? newMeal.copyWith(id: m.id)
                  : m)
              .toList()
          : [...plan.meals, newMeal];

      final updated = List<MealPlan>.from(state);
      updated[planIdx] = plan.copyWith(meals: updatedMeals);
      state = updated;
      _persist();
    } else {
      // No plan — create a new 1-day plan
      final newMeal = PlannedMeal(
        id: uuid.v4(),
        dayIndex: 0,
        mealType: mealType,
        recipe: recipe,
        servings: servings,
        estimatedCost: cost,
        nutrition: nut,
      );
      final newPlan = MealPlan(
        id: uuid.v4(),
        startDate: targetDay,
        durationDays: 1,
        budget: constraints.budget,
        householdSize: constraints.householdSize,
        meals: [newMeal],
      );
      addOrMergePlan(newPlan);
    }
  }

  /// Delete a single day from a plan. If all days are removed, the plan is deleted.
  void deleteDay(String planId, int dayIndex) {
    final planIdx = state.indexWhere((p) => p.id == planId);
    if (planIdx < 0) return;

    final plan = state[planIdx];
    final remaining = plan.meals.where((m) => m.dayIndex != dayIndex).toList();

    if (remaining.isEmpty) {
      deletePlan(planId);
      return;
    }

    final maxDay = remaining.map((m) => m.dayIndex).reduce((a, b) => a > b ? a : b);
    final updated = List<MealPlan>.from(state);
    updated[planIdx] = plan.copyWith(meals: remaining, durationDays: maxDay + 1);
    state = updated;
    _persist();
  }

  void clearAll() {
    state = [];
    _persist();
  }

  MealPlan? extendPlan({
    required String planId,
    required int additionalDays,
    required PlanningEngine engine,
    required UserConstraints constraints,
  }) {
    final planIdx = state.indexWhere((p) => p.id == planId);
    if (planIdx < 0) return null;

    final extended = engine.extendPlan(
      currentPlan: state[planIdx],
      additionalDays: additionalDays,
      constraints: constraints,
    );
    setPlan(extended);
    return extended;
  }

  /// Returns a set of all calendar dates (midnight) covered by any plan.
  Set<DateTime> get allCoveredDates {
    final dates = <DateTime>{};
    for (final plan in state) {
      dates.addAll(_planDates(plan));
    }
    return dates;
  }

  /// Returns a map from calendar date → plan (for the dashboard calendar).
  Map<DateTime, MealPlan> get dateToplanMap {
    final result = <DateTime, MealPlan>{};
    for (final plan in state) {
      for (final date in _planDates(plan)) {
        result[date] = plan;
      }
    }
    return result;
  }

  static List<DateTime> _planDates(MealPlan plan) {
    return List.generate(plan.durationDays, (i) {
      final d = plan.startDate.add(Duration(days: i));
      return DateTime(d.year, d.month, d.day);
    });
  }
}

final allMealPlansProvider =
    StateNotifierProvider<AllMealPlansNotifier, List<MealPlan>>((ref) {
  final db = ref.watch(databaseHelperProvider);
  return AllMealPlansNotifier(db, ref);
});

/// Map from calendar date → MealPlan (for locked day indicators on Dashboard).
final calendarDatePlanMapProvider = Provider<Map<DateTime, MealPlan>>((ref) {
  ref.watch(allMealPlansProvider); // reactive trigger
  return ref.read(allMealPlansProvider.notifier).dateToplanMap;
});



// ─── Legacy ActiveMealPlanNotifier shim ──────────────────────────────────────
// Kept so that PlanPreviewScreen, PlanConfirmationScreen, and other screens
// that still call activeMealPlanProvider.notifier.setPlan() continue to work.
// They operate on a single plan in context (the one that was passed to them).
//
// Screens that need multi-plan management use allMealPlansProvider directly.

class _LegacyActiveMealPlanNotifier extends StateNotifier<MealPlan?> {
  final Ref ref;
  _LegacyActiveMealPlanNotifier(this.ref) : super(null) {
    // Attempt an immediate seed in case plans are already in memory.
    _seedFromAllPlans();

    // Re-seed whenever allMealPlansProvider changes (e.g. after DB load
    // completes) so the active plan is never stuck as null after startup.
    ref.listen<List<MealPlan>>(allMealPlansProvider, (_, plans) {
      if (state == null && plans.isNotEmpty) {
        _seedFromAllPlans();
      }
    });
  }

  void _seedFromAllPlans() {
    final plans = ref.read(allMealPlansProvider);
    if (plans.isEmpty) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final p in plans) {
      final start = DateTime(p.startDate.year, p.startDate.month, p.startDate.day);
      final end = start.add(Duration(days: p.durationDays - 1));
      if (!today.isBefore(start) && !today.isAfter(end)) {
        state = p;
        return;
      }
    }
    state = plans.first;
  }

  void setPlan(MealPlan plan) {
    ref.read(allMealPlansProvider.notifier).addOrMergePlan(plan);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final newStart = DateTime(plan.startDate.year, plan.startDate.month, plan.startDate.day);
    final newEnd = newStart.add(Duration(days: plan.durationDays - 1));
    final newCoversToday = !today.isBefore(newStart) && !today.isAfter(newEnd);

    if (newCoversToday || state == null) {
      state = plan;
    } else {
      final curStart = DateTime(state!.startDate.year, state!.startDate.month, state!.startDate.day);
      final curEnd = curStart.add(Duration(days: state!.durationDays - 1));
      final curCoversToday = !today.isBefore(curStart) && !today.isAfter(curEnd);
      if (!curCoversToday) {
        state = plan;
      }
    }
  }

  void updateMealServings(String mealId, int newServings) {
    if (state == null) return;
    final pricing = ref.read(pricingEngineProvider);
    final nutrition = ref.read(nutritionEngineProvider);
    final updatedMeals = state!.meals.map((m) {
      if (m.id != mealId) return m;
      final cost = pricing.calculateMealCost(
          recipe: m.recipe, servings: newServings, customQuantities: m.customQuantities);
      final nut = nutrition.calculateMealNutrition(
          recipe: m.recipe, servings: newServings, customQuantities: m.customQuantities);
      return m.copyWith(servings: newServings, estimatedCost: cost, nutrition: nut);
    }).toList();
    setPlan(state!.copyWith(meals: updatedMeals));
  }

  void updateIngredientQuantity(String mealId, String ingredientId, double newQuantity) {
    if (state == null) return;
    final pricing = ref.read(pricingEngineProvider);
    final nutrition = ref.read(nutritionEngineProvider);
    final updatedMeals = state!.meals.map((m) {
      if (m.id != mealId) return m;
      final customMap = Map<String, double>.from(m.customQuantities);
      customMap[ingredientId] = newQuantity;
      final cost = pricing.calculateMealCost(
          recipe: m.recipe, servings: m.servings, customQuantities: customMap);
      final nut = nutrition.calculateMealNutrition(
          recipe: m.recipe, servings: m.servings, customQuantities: customMap);
      return m.copyWith(customQuantities: customMap, estimatedCost: cost, nutrition: nut);
    }).toList();
    setPlan(state!.copyWith(meals: updatedMeals));
  }

  void swapMealRecipe(String mealId, Recipe newRecipe) {
    if (state == null) return;
    final pricing = ref.read(pricingEngineProvider);
    final nutrition = ref.read(nutritionEngineProvider);
    final updatedMeals = state!.meals.map((m) {
      if (m.id != mealId) return m;
      final cost = pricing.calculateMealCost(recipe: newRecipe, servings: m.servings);
      final nut = nutrition.calculateMealNutrition(recipe: newRecipe, servings: m.servings);
      return m.copyWith(recipe: newRecipe, customQuantities: {}, estimatedCost: cost, nutrition: nut);
    }).toList();
    setPlan(state!.copyWith(meals: updatedMeals));
  }

  MealPlan? extendPlan({
    required int additionalDays,
    required PlanningEngine engine,
    required UserConstraints constraints,
  }) {
    if (state == null || additionalDays <= 0) return state;
    final extended = engine.extendPlan(
      currentPlan: state!,
      additionalDays: additionalDays,
      constraints: constraints,
    );
    setPlan(extended);
    return extended;
  }
}

/// activeMealPlanProvider: StateNotifierProvider wrapping the legacy shim.
/// All existing screens that call .notifier.setPlan / .swapMealRecipe etc. work unchanged.
/// The shim forwards writes to allMealPlansProvider (source of truth).
final activeMealPlanProvider =
    StateNotifierProvider<_LegacyActiveMealPlanNotifier, MealPlan?>((ref) {
  return _LegacyActiveMealPlanNotifier(ref);
});

/// Convenience computed provider — the plan covering today (read-only).
final todaysPlanProvider = Provider<MealPlan?>((ref) {
  final plans = ref.watch(allMealPlansProvider);
  if (plans.isEmpty) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  for (final plan in plans) {
    final start =
        DateTime(plan.startDate.year, plan.startDate.month, plan.startDate.day);
    final end = start.add(Duration(days: plan.durationDays - 1));
    if (!today.isBefore(start) && !today.isAfter(end)) return plan;
  }
  final upcoming = plans.where((p) {
    final start =
        DateTime(p.startDate.year, p.startDate.month, p.startDate.day);
    return !start.isBefore(today);
  }).toList();
  if (upcoming.isNotEmpty) return upcoming.first;
  return plans.last;
});

// --- Grocery Basket Provider ---

final boughtGroceryItemsProvider = StateProvider<Set<String>>((ref) => {});

final groceryAggregatorProvider = Provider<GroceryAggregator>((ref) {
  final ingMap = ref.watch(ingredientMapProvider);
  final pricing = ref.watch(pricingEngineProvider);
  return GroceryAggregator(ingredientMap: ingMap, pricingEngine: pricing);
});

final groceryBasketProvider = Provider<List<GroceryItem>>((ref) {
  final plan = ref.watch(activeMealPlanProvider);
  final allPlans = ref.watch(allMealPlansProvider);
  final effectivePlan = plan ?? (allPlans.isEmpty ? null : allPlans.first);
  if (effectivePlan == null) return [];

  final aggregator = ref.watch(groceryAggregatorProvider);
  final constraints = ref.watch(userConstraintsProvider);
  final boughtItems = ref.watch(boughtGroceryItemsProvider);

  return aggregator.generateGroceryList(
    plan: effectivePlan,
    pantryStock: constraints.pantryItems,
    boughtItemIds: boughtItems,
  );
});

// --- Cooking Session Providers ---

final cookingTimerEngineProvider =
    ChangeNotifierProvider<CookingTimerEngine>((ref) {
  return CookingTimerEngine();
});

final activeCookingRecipeProvider = StateProvider<Recipe?>((ref) => null);
final activeCookingStepIndexProvider = StateProvider<int>((ref) => 0);

// --- Theme Mode State Provider ---

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const _key = 'tadka_theme_mode_pref';

  ThemeModeNotifier() : super(ThemeMode.light) {
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = prefs.getString(_key);
      if (modeStr == 'dark') {
        state = ThemeMode.dark;
      } else if (modeStr == 'light') {
        state = ThemeMode.light;
      }
    } catch (_) {}
  }

  Future<void> toggleTheme() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(next);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});
