import '../../../core/models/ingredient.dart';
import '../../../core/models/recipe.dart';

class PricingEngine {
  final Map<String, Ingredient> ingredientMap;
  final Map<String, double> userOverrides;

  PricingEngine({
    required this.ingredientMap,
    this.userOverrides = const {},
  });

  double getEffectiveUnitPrice(String ingredientId) {
    if (userOverrides.containsKey(ingredientId)) {
      return userOverrides[ingredientId]!;
    }
    final ing = ingredientMap[ingredientId];
    return ing?.referencePrice ?? 0.05;
  }

  bool hasOverride(String ingredientId) {
    return userOverrides.containsKey(ingredientId);
  }

  double calculateMealCost({
    required Recipe recipe,
    required int servings,
    Map<String, double> customQuantities = const {},
  }) {
    if (recipe.baseServings == 0) return 0.0;
    final servingScale = servings / recipe.baseServings;

    double totalCost = 0.0;
    for (final recIng in recipe.ingredients) {
      final unitPrice = getEffectiveUnitPrice(recIng.ingredientId);
      final rawQty = customQuantities[recIng.ingredientId] ??
          (recIng.quantity * servingScale);

      final ing = ingredientMap[recIng.ingredientId];
      double normalizedQty = rawQty;

      if (ing != null) {
        if (ing.unit == 'pc' && recIng.unit == 'g') {
          final avgGrams = ing.id == 'avocado' ? 150.0 : 50.0;
          normalizedQty = rawQty / avgGrams;
        } else if (ing.unit == 'g' && recIng.unit == 'pc') {
          final avgGrams = ing.id == 'bread' ? 35.0 : 50.0;
          normalizedQty = rawQty * avgGrams;
        } else if (ing.unit == 'ml' && recIng.unit == 'l') {
          normalizedQty = rawQty * 1000.0;
        } else if (ing.unit == 'g' && recIng.unit == 'kg') {
          normalizedQty = rawQty * 1000.0;
        }
      }

      final ingCost = unitPrice * normalizedQty;
      // Cap single ingredient cost to prevent any extreme outlier
      final maxIngCost = 250.0 * servings;
      totalCost += ingCost > maxIngCost ? maxIngCost : ingCost;
    }

    return totalCost;
  }
}
