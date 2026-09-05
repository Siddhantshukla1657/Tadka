import '../../../core/models/ingredient.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/models/recipe.dart';

class NutritionEngine {
  final Map<String, Ingredient> ingredientMap;

  NutritionEngine(this.ingredientMap);

  NutritionInfo calculateMealNutrition({
    required Recipe recipe,
    required int servings,
    Map<String, double> customQuantities = const {},
  }) {
    if (recipe.baseServings == 0) return const NutritionInfo();
    final servingScale = servings / recipe.baseServings;

    double totalCals = 0.0;
    double totalProt = 0.0;
    double totalCarbs = 0.0;
    double totalFat = 0.0;
    double totalFiber = 0.0;

    for (final recIng in recipe.ingredients) {
      final ing = ingredientMap[recIng.ingredientId];
      if (ing == null) continue;

      // Check if user set a custom quantity for this ingredient
      final rawQty = customQuantities[recIng.ingredientId] ??
          (recIng.quantity * servingScale);

      // Normalize quantity to grams basis (nutrition values in Ingredient are per 100g)
      double grams;
      if (recIng.unit == 'g' || recIng.unit == 'ml') {
        grams = rawQty;
      } else if (recIng.unit == 'pc') {
        double avgPieceWeight = 50.0;
        if (ing.id == 'bread') avgPieceWeight = 35.0;
        if (ing.id == 'avocado') avgPieceWeight = 150.0;
        grams = rawQty * avgPieceWeight;
      } else if (recIng.unit == 'kg' || recIng.unit == 'l') {
        grams = rawQty * 1000.0;
      } else {
        grams = rawQty;
      }

      // Safety cap: single ingredient serving should not exceed 500g per serving
      final maxGrams = 500.0 * servings;
      if (grams > maxGrams) grams = maxGrams;

      final gramsFactor = grams / 100.0;

      totalCals += ing.caloriesPer100g * gramsFactor;
      totalProt += ing.proteinPer100g * gramsFactor;
      totalCarbs += ing.carbsPer100g * gramsFactor;
      totalFat += ing.fatPer100g * gramsFactor;
      totalFiber += ing.fiberPer100g * gramsFactor;
    }

    // Safety caps per meal to protect against any data anomalies
    final maxCals = 1500.0 * servings;
    final maxProt = 120.0 * servings;
    final maxCarbs = 200.0 * servings;
    final maxFat = 100.0 * servings;
    final maxFiber = 50.0 * servings;

    return NutritionInfo(
      calories: totalCals > maxCals ? maxCals : totalCals,
      protein: totalProt > maxProt ? maxProt : totalProt,
      carbs: totalCarbs > maxCarbs ? maxCarbs : totalCarbs,
      fat: totalFat > maxFat ? maxFat : totalFat,
      fiber: totalFiber > maxFiber ? maxFiber : totalFiber,
    );
  }
}
