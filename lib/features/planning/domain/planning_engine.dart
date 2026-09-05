import 'dart:math';
import 'package:uuid/uuid.dart';

import '../../../core/models/ingredient.dart';
import '../../../core/models/meal_plan.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/models/recipe.dart';
import '../../../core/models/user_constraints.dart';
import '../../../core/theme/app_theme.dart';
import '../../nutrition/domain/nutrition_engine.dart';
import '../../pricing/domain/pricing_engine.dart';

enum RethinkDirective {
  none,
  cheaper,
  healthier,
  fasterCooking,
  moreIndian,
  moreInternational,
  moreVariety,
}

class PlanningEngine {
  final List<Recipe> allRecipes;
  final Map<String, Ingredient> ingredientMap;
  final NutritionEngine nutritionEngine;
  final PricingEngine pricingEngine;

  PlanningEngine({
    required this.allRecipes,
    required this.ingredientMap,
    required this.nutritionEngine,
    required this.pricingEngine,
  });

  bool isEligibleForAppliances(Recipe recipe, List<String> ownedAppliances) {
    for (final req in recipe.appliances) {
      if (!ownedAppliances.contains(req)) {
        return false;
      }
    }
    return true;
  }

  bool isEligibleForDiet(Recipe recipe, String dietPref) {
    final recipeDiet = AppTheme.normalizeDietName(recipe.dietType);
    final pref = AppTheme.normalizeDietName(dietPref);

    switch (pref) {
      case 'Vegan':
        return recipeDiet == 'Vegan';
      case 'Vegetarian':
        return recipeDiet == 'Vegetarian' || recipeDiet == 'Vegan';
      case 'Eggetarian':
        return recipeDiet == 'Eggetarian' ||
            recipeDiet == 'Vegetarian' ||
            recipeDiet == 'Vegan';
      case 'Non-Veg':
      case 'Mixed':
      default:
        return true;
    }
  }

  MealPlan generatePlan({
    required UserConstraints constraints,
    RethinkDirective directive = RethinkDirective.none,
    DateTime? startDate,
  }) {
    // 1. Filter candidate recipes by appliance eligibility and diet
    var candidates = allRecipes.where((r) {
      final applianceOk =
          isEligibleForAppliances(r, constraints.appliancesOwned);
      final dietOk = isEligibleForDiet(r, constraints.dietaryPreference);
      return applianceOk && dietOk;
    }).toList();

    // Fallback if filter is too restrictive: relax appliances or diet if needed
    if (candidates.isEmpty) {
      candidates = allRecipes
          .where((r) => isEligibleForDiet(r, constraints.dietaryPreference))
          .toList();
    }
    if (candidates.isEmpty) {
      candidates = List.from(allRecipes);
    }

    // 2. Adjust scoring weights according to directive
    double budgetWeight = 1.0;
    double proteinWeight = 1.0;
    double timeWeight = 1.0;
    double targetIndianRatio = constraints.cuisineIndianRatio;

    switch (directive) {
      case RethinkDirective.cheaper:
        budgetWeight = 2.5;
        break;
      case RethinkDirective.healthier:
        proteinWeight = 2.5;
        break;
      case RethinkDirective.fasterCooking:
        timeWeight = 3.0;
        break;
      case RethinkDirective.moreIndian:
        targetIndianRatio = min(1.0, targetIndianRatio + 0.35);
        break;
      case RethinkDirective.moreInternational:
        targetIndianRatio = max(0.0, targetIndianRatio - 0.35);
        break;
      case RethinkDirective.moreVariety:
      case RethinkDirective.none:
        break;
    }

    // 3. Separate candidate pools by meal slot
    final breakfasts = candidates.where((r) => r.mealType == 'Breakfast').toList();
    final lunches = candidates.where((r) => r.mealType == 'Lunch').toList();
    final dinners = candidates.where((r) => r.mealType == 'Dinner').toList();
    final snacks = candidates.where((r) => r.mealType == 'Snack').toList();

    final random = Random();
    final plannedMeals = <PlannedMeal>[];
    final scheduledRecipeIds = <String>{};

    // Memoize recipe cost and nutrition per serving for this plan generation
    final costCache = <String, double>{};
    final nutritionCache = <String, NutritionInfo>{};

    // Budget-adaptive target per meal
    final totalMealsCount = constraints.planDurationDays * (snacks.isNotEmpty ? 3.5 : 3.0);
    final targetMealCost = constraints.budget > 0
        ? (constraints.budget / totalMealsCount)
        : 90.0;

    double getCost(Recipe r) => costCache.putIfAbsent(
          r.id,
          () => pricingEngine.calculateMealCost(
            recipe: r,
            servings: constraints.householdSize,
          ),
        );

    NutritionInfo getNutrition(Recipe r) => nutritionCache.putIfAbsent(
          r.id,
          () => nutritionEngine.calculateMealNutrition(
            recipe: r,
            servings: constraints.householdSize,
          ),
        );

    for (int day = 0; day < constraints.planDurationDays; day++) {
      // Determine cuisine target for this day based on targetIndianRatio
      final preferIndian = random.nextDouble() < targetIndianRatio;

      // Select Breakfast
      final bCandidate = _selectBestRecipe(
        pool: breakfasts.isNotEmpty ? breakfasts : candidates,
        preferIndian: preferIndian,
        scheduledIds: scheduledRecipeIds,
        servings: constraints.householdSize,
        targetMealCost: targetMealCost,
        budgetWeight: budgetWeight,
        proteinWeight: proteinWeight,
        timeWeight: timeWeight,
        random: random,
        getCost: getCost,
        getNutrition: getNutrition,
      );
      scheduledRecipeIds.add(bCandidate.id);
      plannedMeals.add(_buildPlannedMeal(bCandidate, day, 'Breakfast', constraints));

      // Select Lunch
      final lCandidate = _selectBestRecipe(
        pool: lunches.isNotEmpty ? lunches : candidates,
        preferIndian: preferIndian,
        scheduledIds: scheduledRecipeIds,
        servings: constraints.householdSize,
        targetMealCost: targetMealCost,
        budgetWeight: budgetWeight,
        proteinWeight: proteinWeight,
        timeWeight: timeWeight,
        random: random,
        getCost: getCost,
        getNutrition: getNutrition,
      );
      scheduledRecipeIds.add(lCandidate.id);
      plannedMeals.add(_buildPlannedMeal(lCandidate, day, 'Lunch', constraints));

      // Select Dinner
      final dCandidate = _selectBestRecipe(
        pool: dinners.isNotEmpty ? dinners : candidates,
        preferIndian: !preferIndian, // alternate for variety
        scheduledIds: scheduledRecipeIds,
        servings: constraints.householdSize,
        targetMealCost: targetMealCost,
        budgetWeight: budgetWeight,
        proteinWeight: proteinWeight,
        timeWeight: timeWeight,
        random: random,
        getCost: getCost,
        getNutrition: getNutrition,
      );
      scheduledRecipeIds.add(dCandidate.id);
      plannedMeals.add(_buildPlannedMeal(dCandidate, day, 'Dinner', constraints));

      // Optional Snack every 2 days
      if (day % 2 == 0 && snacks.isNotEmpty) {
        final sCandidate = _selectBestRecipe(
          pool: snacks,
          preferIndian: preferIndian,
          scheduledIds: scheduledRecipeIds,
          servings: constraints.householdSize,
          targetMealCost: targetMealCost,
          budgetWeight: budgetWeight,
          proteinWeight: proteinWeight,
          timeWeight: timeWeight,
          random: random,
          getCost: getCost,
          getNutrition: getNutrition,
        );
        scheduledRecipeIds.add(sCandidate.id);
        plannedMeals.add(_buildPlannedMeal(sCandidate, day, 'Snack', constraints));
      }
    }

    return MealPlan(
      id: const Uuid().v4(),
      startDate: startDate ?? DateTime.now(),
      durationDays: constraints.planDurationDays,
      budget: constraints.budget,
      householdSize: constraints.householdSize,
      meals: plannedMeals,
    );
  }

  /// Appends [additionalDays] to an existing [currentPlan] without modifying or
  /// losing any of the existing meals.
  ///
  /// Preserves all previously generated meals, tracks used recipe IDs to
  /// maintain variety, and scales the budget proportionally if set.
  MealPlan extendPlan({
    required MealPlan currentPlan,
    required int additionalDays,
    required UserConstraints constraints,
  }) {
    if (additionalDays <= 0) return currentPlan;

    // 1. Filter recipes matching dietary & appliance constraints (same logic as generatePlan)
    var candidates = allRecipes.where((r) {
      final applianceOk = isEligibleForAppliances(r, constraints.appliancesOwned);
      final dietOk = isEligibleForDiet(r, constraints.dietaryPreference);
      return applianceOk && dietOk;
    }).toList();
    if (candidates.isEmpty) {
      candidates = allRecipes
          .where((r) => isEligibleForDiet(r, constraints.dietaryPreference))
          .toList();
    }
    if (candidates.isEmpty) candidates = List.from(allRecipes);

    const budgetWeight = 1.0;
    const proteinWeight = 1.0;
    const timeWeight = 1.0;
    final targetIndianRatio = constraints.cuisineIndianRatio;

    // 2. Separate candidate pools by meal slot
    final breakfasts = candidates.where((r) => r.mealType == 'Breakfast').toList();
    final lunches = candidates.where((r) => r.mealType == 'Lunch').toList();
    final dinners = candidates.where((r) => r.mealType == 'Dinner').toList();
    final snacks = candidates.where((r) => r.mealType == 'Snack').toList();

    final random = Random();
    final plannedMeals = List<PlannedMeal>.from(currentPlan.meals);
    // Track recipes already scheduled in the current plan to maintain variety
    final scheduledRecipeIds = currentPlan.meals.map((m) => m.recipe.id).toSet();

    final costCache = <String, double>{};
    final nutritionCache = <String, NutritionInfo>{};

    final newTotalDays = currentPlan.durationDays + additionalDays;
    final totalMealsCount = newTotalDays * (snacks.isNotEmpty ? 3.5 : 3.0);
    final targetMealCost = constraints.budget > 0
        ? ((constraints.budget / max(1, constraints.planDurationDays) * newTotalDays) / totalMealsCount)
        : 90.0;

    double getCost(Recipe r) => costCache.putIfAbsent(
          r.id,
          () => pricingEngine.calculateMealCost(
            recipe: r,
            servings: constraints.householdSize,
          ),
        );

    NutritionInfo getNutrition(Recipe r) => nutritionCache.putIfAbsent(
          r.id,
          () => nutritionEngine.calculateMealNutrition(
            recipe: r,
            servings: constraints.householdSize,
          ),
        );

    final startDay = currentPlan.durationDays;
    final endDay = startDay + additionalDays;

    for (int day = startDay; day < endDay; day++) {
      final preferIndian = random.nextDouble() < targetIndianRatio;

      // Breakfast
      final bCandidate = _selectBestRecipe(
        pool: breakfasts.isNotEmpty ? breakfasts : candidates,
        preferIndian: preferIndian,
        scheduledIds: scheduledRecipeIds,
        servings: constraints.householdSize,
        targetMealCost: targetMealCost,
        budgetWeight: budgetWeight,
        proteinWeight: proteinWeight,
        timeWeight: timeWeight,
        random: random,
        getCost: getCost,
        getNutrition: getNutrition,
      );
      scheduledRecipeIds.add(bCandidate.id);
      plannedMeals.add(_buildPlannedMeal(bCandidate, day, 'Breakfast', constraints));

      // Lunch
      final lCandidate = _selectBestRecipe(
        pool: lunches.isNotEmpty ? lunches : candidates,
        preferIndian: preferIndian,
        scheduledIds: scheduledRecipeIds,
        servings: constraints.householdSize,
        targetMealCost: targetMealCost,
        budgetWeight: budgetWeight,
        proteinWeight: proteinWeight,
        timeWeight: timeWeight,
        random: random,
        getCost: getCost,
        getNutrition: getNutrition,
      );
      scheduledRecipeIds.add(lCandidate.id);
      plannedMeals.add(_buildPlannedMeal(lCandidate, day, 'Lunch', constraints));

      // Dinner
      final dCandidate = _selectBestRecipe(
        pool: dinners.isNotEmpty ? dinners : candidates,
        preferIndian: preferIndian,
        scheduledIds: scheduledRecipeIds,
        servings: constraints.householdSize,
        targetMealCost: targetMealCost,
        budgetWeight: budgetWeight,
        proteinWeight: proteinWeight,
        timeWeight: timeWeight,
        random: random,
        getCost: getCost,
        getNutrition: getNutrition,
      );
      scheduledRecipeIds.add(dCandidate.id);
      plannedMeals.add(_buildPlannedMeal(dCandidate, day, 'Dinner', constraints));

      // Optional Snack every 2 days
      if (day % 2 == 0 && snacks.isNotEmpty) {
        final sCandidate = _selectBestRecipe(
          pool: snacks,
          preferIndian: preferIndian,
          scheduledIds: scheduledRecipeIds,
          servings: constraints.householdSize,
          targetMealCost: targetMealCost,
          budgetWeight: budgetWeight,
          proteinWeight: proteinWeight,
          timeWeight: timeWeight,
          random: random,
          getCost: getCost,
          getNutrition: getNutrition,
        );
        scheduledRecipeIds.add(sCandidate.id);
        plannedMeals.add(_buildPlannedMeal(sCandidate, day, 'Snack', constraints));
      }
    }

    final newBudget = currentPlan.budget > 0
        ? (currentPlan.budget / max(1, currentPlan.durationDays)) * newTotalDays
        : 0.0;

    return MealPlan(
      id: currentPlan.id,
      startDate: currentPlan.startDate,
      durationDays: newTotalDays,
      budget: newBudget,
      householdSize: constraints.householdSize,
      meals: plannedMeals,
    );
  }

  Recipe _selectBestRecipe({
    required List<Recipe> pool,
    required bool preferIndian,
    required Set<String> scheduledIds,
    required int servings,
    required double targetMealCost,
    required double budgetWeight,
    required double proteinWeight,
    required double timeWeight,
    required Random random,
    required double Function(Recipe) getCost,
    required NutritionInfo Function(Recipe) getNutrition,
  }) {
    // Score each recipe in candidate sample (caps computation for large catalogs)
    Recipe? bestRecipe;
    double highestScore = -999999.0;

    final candidates = pool.length > 60
        ? (List<Recipe>.from(pool)..shuffle(random)).take(60)
        : pool;

    // Scale allowed recipe ceiling dynamically with user's budget
    final maxAllowedCostPerServ = max(250.0, (targetMealCost / max(1, servings)) * 2.0);

    for (final recipe in candidates) {
      final cost = getCost(recipe);
      final nutrition = getNutrition(recipe);
      final costPerServing = cost / max(1, servings);
      final calsPerServing = nutrition.calories / max(1, servings);

      // Skip recipes with unrealistic cost or calories per serving
      if (costPerServing > maxAllowedCostPerServ || calsPerServing > 1200.0) {
        continue;
      }

      double score = 0.0;

      // 1. Cuisine match score
      if (preferIndian && recipe.cuisine == 'Indian') score += 30.0;
      if (!preferIndian && recipe.cuisine == 'International') score += 30.0;

      // 2. Variety penalty: heavily penalize if already used in this plan
      if (scheduledIds.contains(recipe.id)) {
        score -= 75.0;
      }

      // 3. Time score (shorter is better, especially for fasterCooking directive)
      score -= (recipe.totalTimeMin * 0.5) * timeWeight;

      // 4. Budget-Adaptive Cost Scoring:
      final costDiff = cost - targetMealCost;
      if (costDiff > 0) {
        // Exceeds target meal budget: penalize proportionally to how far over budget it is
        score -= (costDiff / max(1.0, targetMealCost)) * 25.0 * budgetWeight;
      } else {
        // Within or under budget:
        if (targetMealCost >= 120.0) {
          // Generous/higher budget: reward richer recipes with premium ingredients (paneer, meat, nuts)
          // instead of forcing bare-minimum cheapest staples!
          final budgetUtilization = (cost / targetMealCost).clamp(0.0, 1.0);
          score += budgetUtilization * 20.0;
        } else {
          // Tight budget: reward cost savings
          score += (-costDiff / max(1.0, targetMealCost)) * 15.0 * budgetWeight;
        }
      }

      // 5. Nutrition score (protein boost capped to prevent gaming by outliers)
      final protPerServ = nutrition.protein / max(1, servings);
      score += (min(protPerServ, 35.0) * 1.5) * proteinWeight;

      // Add a small randomized tie-breaker
      score += random.nextDouble() * 5.0;

      if (score > highestScore) {
        highestScore = score;
        bestRecipe = recipe;
      }
    }

    return bestRecipe ?? pool.first;
  }

  PlannedMeal _buildPlannedMeal(
    Recipe recipe,
    int dayIndex,
    String mealType,
    UserConstraints constraints,
  ) {
    final cost = pricingEngine.calculateMealCost(
      recipe: recipe,
      servings: constraints.householdSize,
    );
    final nutrition = nutritionEngine.calculateMealNutrition(
      recipe: recipe,
      servings: constraints.householdSize,
    );

    return PlannedMeal(
      id: const Uuid().v4(),
      dayIndex: dayIndex,
      mealType: mealType,
      recipe: recipe,
      servings: constraints.householdSize,
      estimatedCost: cost,
      nutrition: nutrition,
    );
  }
}
