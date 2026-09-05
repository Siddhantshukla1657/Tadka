import 'package:flutter_test/flutter_test.dart';
import 'package:tadka/core/models/ingredient.dart';
import 'package:tadka/core/models/meal_plan.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/features/grocery/domain/grocery_aggregator.dart';
import 'package:tadka/features/pricing/domain/pricing_engine.dart';

void main() {
  group('GroceryAggregator Tests', () {
    late Map<String, Ingredient> sampleIngredients;
    late PricingEngine pricingEngine;
    late GroceryAggregator groceryAggregator;

    setUp(() {
      sampleIngredients = {
        'tomato': const Ingredient(
          id: 'tomato',
          name: 'Tomato',
          category: 'Vegetables',
          unit: 'g',
          referencePrice: 0.04,
          caloriesPer100g: 18,
          proteinPer100g: 0.9,
          carbsPer100g: 3.9,
          fatPer100g: 0.2,
          fiberPer100g: 1.2,
        ),
      };

      pricingEngine = PricingEngine(ingredientMap: sampleIngredients);
      groceryAggregator = GroceryAggregator(
        ingredientMap: sampleIngredients,
        pricingEngine: pricingEngine,
      );
    });

    test('Sums ingredient quantities across multiple meals', () {
      const recipe = Recipe(
        id: 'r1',
        title: 'Tomato Soup',
        description: 'Soup',
        cuisine: 'Indian',
        region: 'North',
        mealType: 'Dinner',
        dietType: 'Vegetarian',
        baseServings: 2,
        prepMin: 5,
        cookMin: 10,
        appliances: ['Stovetop'],
        ingredients: [
          RecipeIngredient(ingredientId: 'tomato', quantity: 200, unit: 'g'),
        ],
        steps: [],
      );

      // 2 meals, each 2 servings = 200g + 200g = 400g total
      final plan = MealPlan(
        id: 'p1',
        startDate: DateTime.now(),
        durationDays: 2,
        budget: 500,
        householdSize: 2,
        meals: [
          const PlannedMeal(
            id: 'm1',
            dayIndex: 0,
            mealType: 'Dinner',
            recipe: recipe,
            servings: 2,
          ),
          const PlannedMeal(
            id: 'm2',
            dayIndex: 1,
            mealType: 'Dinner',
            recipe: recipe,
            servings: 2,
          ),
        ],
      );

      final list = groceryAggregator.generateGroceryList(plan: plan);
      expect(list.length, equals(1));
      expect(list.first.totalRawQuantity, equals(400.0));
      expect(list.first.purchasableQuantity, equals(500.0)); // rounded to 500g
    });

    test('Correctly deducts pantry stock from grocery list', () {
      const recipe = Recipe(
        id: 'r1',
        title: 'Tomato Soup',
        description: 'Soup',
        cuisine: 'Indian',
        region: 'North',
        mealType: 'Dinner',
        dietType: 'Vegetarian',
        baseServings: 2,
        prepMin: 5,
        cookMin: 10,
        appliances: ['Stovetop'],
        ingredients: [
          RecipeIngredient(ingredientId: 'tomato', quantity: 300, unit: 'g'),
        ],
        steps: [],
      );

      final plan = MealPlan(
        id: 'p1',
        startDate: DateTime.now(),
        durationDays: 1,
        budget: 500,
        householdSize: 2,
        meals: [
          const PlannedMeal(
            id: 'm1',
            dayIndex: 0,
            mealType: 'Dinner',
            recipe: recipe,
            servings: 2,
          ),
        ],
      );

      // User already has 100g tomato in pantry
      final list = groceryAggregator.generateGroceryList(
        plan: plan,
        pantryStock: {'tomato': 100.0},
      );

      expect(list.length, equals(1));
      expect(list.first.totalRawQuantity, equals(300.0));
      expect(list.first.ownedInPantry, equals(100.0));
      expect(list.first.netQuantityNeeded, equals(200.0));
    });
  });
}
