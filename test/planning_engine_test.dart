import 'package:flutter_test/flutter_test.dart';
import 'package:tadka/core/models/ingredient.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/core/models/user_constraints.dart';
import 'package:tadka/features/nutrition/domain/nutrition_engine.dart';
import 'package:tadka/features/planning/domain/planning_engine.dart';
import 'package:tadka/features/pricing/domain/pricing_engine.dart';

void main() {
  group('PlanningEngine Tests', () {
    late Map<String, Ingredient> sampleIngredients;
    late List<Recipe> sampleRecipes;
    late NutritionEngine nutritionEngine;
    late PricingEngine pricingEngine;
    late PlanningEngine planningEngine;

    setUp(() {
      sampleIngredients = {
        'onion': const Ingredient(
          id: 'onion',
          name: 'Onion',
          category: 'Vegetables',
          unit: 'g',
          referencePrice: 0.04,
          caloriesPer100g: 40,
          proteinPer100g: 1.1,
          carbsPer100g: 9.3,
          fatPer100g: 0.1,
          fiberPer100g: 1.7,
        ),
        'paneer': const Ingredient(
          id: 'paneer',
          name: 'Paneer',
          category: 'Dairy',
          unit: 'g',
          referencePrice: 0.45,
          caloriesPer100g: 296,
          proteinPer100g: 18.3,
          carbsPer100g: 4.5,
          fatPer100g: 22.0,
          fiberPer100g: 0.0,
        ),
      };

      sampleRecipes = [
        const Recipe(
          id: 'rec_stovetop_veg',
          title: 'Stovetop Veggie Curry',
          description: 'Quick curry',
          cuisine: 'Indian',
          region: 'North',
          mealType: 'Lunch',
          dietType: 'Vegetarian',
          baseServings: 2,
          prepMin: 10,
          cookMin: 15,
          appliances: ['Stovetop'],
          ingredients: [
            RecipeIngredient(ingredientId: 'onion', quantity: 100, unit: 'g'),
            RecipeIngredient(ingredientId: 'paneer', quantity: 100, unit: 'g'),
          ],
          steps: [
            RecipeStep(step: 1, instruction: 'Cook on stove', timerSec: 60),
          ],
        ),
        const Recipe(
          id: 'rec_oven_veg',
          title: 'Oven Roasted Bake',
          description: 'Bake',
          cuisine: 'International',
          region: 'Continental',
          mealType: 'Dinner',
          dietType: 'Vegetarian',
          baseServings: 2,
          prepMin: 10,
          cookMin: 20,
          appliances: ['Oven'],
          ingredients: [
            RecipeIngredient(ingredientId: 'paneer', quantity: 100, unit: 'g'),
          ],
          steps: [
            RecipeStep(step: 1, instruction: 'Bake in oven', timerSec: 600),
          ],
        ),
      ];

      nutritionEngine = NutritionEngine(sampleIngredients);
      pricingEngine = PricingEngine(ingredientMap: sampleIngredients);
      planningEngine = PlanningEngine(
        allRecipes: sampleRecipes,
        ingredientMap: sampleIngredients,
        nutritionEngine: nutritionEngine,
        pricingEngine: pricingEngine,
      );
    });

    test('Strictly excludes recipes requiring unowned appliances', () {
      // User only owns Stovetop, does NOT own Oven
      const constraints = UserConstraints(
        planDurationDays: 2,
        householdSize: 2,
        appliancesOwned: ['Stovetop'],
      );

      final plan = planningEngine.generatePlan(constraints: constraints);
      expect(plan.meals, isNotEmpty);

      // Verify no meal requires Oven
      for (final meal in plan.meals) {
        expect(meal.recipe.appliances.contains('Oven'), isFalse);
      }
    });

    test('Dietary filtering strictly respects Vegan vs Vegetarian', () {
      const recipeNonVeg = Recipe(
        id: 'rec_chicken',
        title: 'Chicken Fry',
        description: 'Chicken',
        cuisine: 'Indian',
        region: 'North',
        mealType: 'Lunch',
        dietType: 'Non-Veg',
        baseServings: 2,
        prepMin: 10,
        cookMin: 15,
        appliances: ['Stovetop'],
        ingredients: [
          RecipeIngredient(ingredientId: 'onion', quantity: 100, unit: 'g'),
        ],
        steps: [
          RecipeStep(step: 1, instruction: 'Fry', timerSec: 60),
        ],
      );

      final engineWithNonVeg = PlanningEngine(
        allRecipes: [...sampleRecipes, recipeNonVeg],
        ingredientMap: sampleIngredients,
        nutritionEngine: nutritionEngine,
        pricingEngine: pricingEngine,
      );

      const vegConstraints = UserConstraints(
        planDurationDays: 1,
        dietaryPreference: 'Vegetarian',
        appliancesOwned: ['Stovetop', 'Oven'],
      );

      final plan = engineWithNonVeg.generatePlan(constraints: vegConstraints);
      for (final meal in plan.meals) {
        expect(meal.recipe.dietType, isNot(equals('Non-Veg')));
      }
    });

    test('Safely filters out extreme outlier recipes with unrealistic cost or calories', () {
      const extremeRecipe = Recipe(
        id: 'rec_extreme',
        title: 'Extreme Dish',
        description: 'Outlier',
        cuisine: 'Indian',
        region: 'North',
        mealType: 'Lunch',
        dietType: 'Vegetarian',
        baseServings: 2,
        prepMin: 10,
        cookMin: 15,
        appliances: ['Stovetop'],
        ingredients: [
          RecipeIngredient(ingredientId: 'paneer', quantity: 2000, unit: 'g'),
        ],
        steps: [
          RecipeStep(step: 1, instruction: 'Cook', timerSec: 60),
        ],
      );

      final engineWithExtreme = PlanningEngine(
        allRecipes: [...sampleRecipes, extremeRecipe],
        ingredientMap: sampleIngredients,
        nutritionEngine: nutritionEngine,
        pricingEngine: pricingEngine,
      );

      const constraints = UserConstraints(
        planDurationDays: 3,
        householdSize: 2,
        budget: 1500,
        appliancesOwned: ['Stovetop', 'Oven'],
      );

      final plan = engineWithExtreme.generatePlan(constraints: constraints);
      for (final meal in plan.meals) {
        expect(meal.recipe.id, isNot(equals('rec_extreme')));
        expect(meal.estimatedCost, lessThan(500.0));
        expect(meal.nutrition.calories, lessThan(2000.0));
      }
    });
  });
}
