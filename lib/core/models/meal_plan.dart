import 'dart:convert';
import 'recipe.dart';
import 'nutrition.dart';

class PlannedMeal {
  final String id;
  final int dayIndex; // 0, 1, ..., duration-1
  final String mealType; // Breakfast, Lunch, Dinner, Snack
  final Recipe recipe;
  final int servings;
  final Map<String, double> customQuantities; // ingredientId -> custom quantity override
  final double estimatedCost;
  final NutritionInfo nutrition;

  const PlannedMeal({
    required this.id,
    required this.dayIndex,
    required this.mealType,
    required this.recipe,
    required this.servings,
    this.customQuantities = const {},
    this.estimatedCost = 0.0,
    this.nutrition = const NutritionInfo(),
  });

  PlannedMeal copyWith({
    String? id,
    int? dayIndex,
    String? mealType,
    Recipe? recipe,
    int? servings,
    Map<String, double>? customQuantities,
    double? estimatedCost,
    NutritionInfo? nutrition,
  }) {
    return PlannedMeal(
      id: id ?? this.id,
      dayIndex: dayIndex ?? this.dayIndex,
      mealType: mealType ?? this.mealType,
      recipe: recipe ?? this.recipe,
      servings: servings ?? this.servings,
      customQuantities: customQuantities ?? this.customQuantities,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      nutrition: nutrition ?? this.nutrition,
    );
  }

  Map<String, dynamic> toMap(String planId) {
    return {
      'id': id,
      'plan_id': planId,
      'day_index': dayIndex,
      'meal_type': mealType,
      'recipe_id': recipe.id,
      'servings': servings,
      'custom_qty_json': jsonEncode(customQuantities),
      'estimated_cost': estimatedCost,
      'calories': nutrition.calories,
      'protein': nutrition.protein,
      'carbs': nutrition.carbs,
      'fat': nutrition.fat,
      'fiber': nutrition.fiber,
    };
  }
}

class MealPlan {
  final String id;
  final DateTime startDate;
  final int durationDays;
  final double budget;
  final int householdSize;
  final List<PlannedMeal> meals;

  const MealPlan({
    required this.id,
    required this.startDate,
    required this.durationDays,
    required this.budget,
    required this.householdSize,
    required this.meals,
  });

  double get totalEstimatedCost =>
      meals.fold(0.0, (sum, m) => sum + m.estimatedCost);

  NutritionInfo get averageDailyNutrition {
    if (durationDays == 0 || meals.isEmpty) return const NutritionInfo();
    final total = meals.fold<NutritionInfo>(
      const NutritionInfo(),
      (sum, m) => sum + m.nutrition,
    );
    return total.scale(1.0 / durationDays);
  }

  List<PlannedMeal> mealsForDay(int dayIndex) {
    return meals.where((m) => m.dayIndex == dayIndex).toList()
      ..sort((a, b) {
        const order = {'Breakfast': 0, 'Lunch': 1, 'Snack': 2, 'Dinner': 3};
        return (order[a.mealType] ?? 9).compareTo(order[b.mealType] ?? 9);
      });
  }

  MealPlan copyWith({
    String? id,
    DateTime? startDate,
    int? durationDays,
    double? budget,
    int? householdSize,
    List<PlannedMeal>? meals,
  }) {
    return MealPlan(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      durationDays: durationDays ?? this.durationDays,
      budget: budget ?? this.budget,
      householdSize: householdSize ?? this.householdSize,
      meals: meals ?? this.meals,
    );
  }
}
