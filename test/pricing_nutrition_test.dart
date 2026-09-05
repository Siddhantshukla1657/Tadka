import 'package:flutter_test/flutter_test.dart';
import 'package:tadka/core/models/ingredient.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/features/nutrition/domain/nutrition_engine.dart';
import 'package:tadka/features/pricing/domain/pricing_engine.dart';

void main() {
  group('Pricing and Nutrition Engine Tests', () {
    late Map<String, Ingredient> sampleIngredients;
    late Recipe sampleRecipe;

    setUp(() {
      sampleIngredients = {
        'chicken': const Ingredient(
          id: 'chicken',
          name: 'Chicken',
          category: 'Meat',
          unit: 'g',
          referencePrice: 0.30,
          caloriesPer100g: 165,
          proteinPer100g: 31.0,
          carbsPer100g: 0.0,
          fatPer100g: 3.6,
          fiberPer100g: 0.0,
        ),
      };

      sampleRecipe = const Recipe(
        id: 'r_chicken',
        title: 'Grilled Chicken',
        description: 'Chicken',
        cuisine: 'International',
        region: 'Continental',
        mealType: 'Dinner',
        dietType: 'Non-Veg',
        baseServings: 2,
        prepMin: 5,
        cookMin: 15,
        appliances: ['Stovetop'],
        ingredients: [
          RecipeIngredient(ingredientId: 'chicken', quantity: 200, unit: 'g'),
        ],
        steps: [],
      );
    });

    test('Nutrition scales linearly with serving count', () {
      final nutritionEngine = NutritionEngine(sampleIngredients);

      // Base serving 2 = 200g chicken = 2 * (165 cal, 31g prot) = 330 cal, 62g prot
      final nut2 = nutritionEngine.calculateMealNutrition(
        recipe: sampleRecipe,
        servings: 2,
      );
      expect(nut2.calories, closeTo(330, 0.1));
      expect(nut2.protein, closeTo(62.0, 0.1));

      // 4 servings = 400g chicken = 660 cal, 124g prot
      final nut4 = nutritionEngine.calculateMealNutrition(
        recipe: sampleRecipe,
        servings: 4,
      );
      expect(nut4.calories, closeTo(660, 0.1));
      expect(nut4.protein, closeTo(124.0, 0.1));
    });

    test('User price override takes precedence over reference price', () {
      // Without override: 200g @ 0.30/g = 60.0
      final pricingDefault = PricingEngine(ingredientMap: sampleIngredients);
      final costDefault = pricingDefault.calculateMealCost(
        recipe: sampleRecipe,
        servings: 2,
      );
      expect(costDefault, closeTo(60.0, 0.01));

      // With user override of 0.25/g: 200g @ 0.25/g = 50.0
      final pricingOverridden = PricingEngine(
        ingredientMap: sampleIngredients,
        userOverrides: {'chicken': 0.25},
      );
      final costOverridden = pricingOverridden.calculateMealCost(
        recipe: sampleRecipe,
        servings: 2,
      );
      expect(costOverridden, closeTo(50.0, 0.01));
    });
  });
}
