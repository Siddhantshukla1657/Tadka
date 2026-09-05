import 'dart:math';

import '../../../core/models/grocery_item.dart';
import '../../../core/models/ingredient.dart';
import '../../../core/models/meal_plan.dart';
import '../../pricing/domain/pricing_engine.dart';

class GroceryAggregator {
  final Map<String, Ingredient> ingredientMap;
  final PricingEngine pricingEngine;

  GroceryAggregator({
    required this.ingredientMap,
    required this.pricingEngine,
  });

  List<GroceryItem> generateGroceryList({
    required MealPlan plan,
    Map<String, double> pantryStock = const {},
    Set<String> boughtItemIds = const {},
  }) {
    // 1. Accumulate raw quantities per ingredient ID across all meals in the plan
    final Map<String, double> rawTotals = {};

    for (final meal in plan.meals) {
      final recipe = meal.recipe;
      final servingScale =
          recipe.baseServings > 0 ? meal.servings / recipe.baseServings : 1.0;

      for (final recIng in recipe.ingredients) {
        if (recIng.optional) continue;

        final ingId = recIng.ingredientId;
        final qty = meal.customQuantities[ingId] ??
            (recIng.quantity * servingScale);

        final ing = ingredientMap[ingId];
        double normalizedQty = qty;
        if (ing != null) {
          if (ing.unit == 'pc' && recIng.unit == 'g') {
            final avgGrams = ingId == 'avocado' ? 150.0 : 50.0;
            normalizedQty = (qty / avgGrams).ceilToDouble();
          } else if (ing.unit == 'g' && recIng.unit == 'pc') {
            final avgGrams = ingId == 'bread' ? 35.0 : 50.0;
            normalizedQty = qty * avgGrams;
          }
        }

        rawTotals[ingId] = (rawTotals[ingId] ?? 0.0) + normalizedQty;
      }
    }

    // 2. Compute net needed, purchasable rounding, and estimated cost
    final List<GroceryItem> items = [];

    for (final entry in rawTotals.entries) {
      final ingId = entry.key;
      final totalRaw = entry.value;
      final ingredient = ingredientMap[ingId];
      if (ingredient == null) continue;

      final owned = pantryStock[ingId] ?? 0.0;
      final netNeeded = max(0.0, totalRaw - owned);

      // If user already owns enough in pantry and doesn't need to buy,
      // we still show it or skip it based on whether netNeeded > 0.
      if (netNeeded <= 0.0) continue;

      final rounding = _computePurchasableUnit(netNeeded, ingredient.unit);

      final effectiveUnitPrice = pricingEngine.getEffectiveUnitPrice(ingId);
      final estimatedCost = effectiveUnitPrice * netNeeded;
      final hasOverride = pricingEngine.hasOverride(ingId);
      final isBought = boughtItemIds.contains(ingId);

      items.add(
        GroceryItem(
          ingredient: ingredient,
          totalRawQuantity: totalRaw,
          rawUnit: ingredient.unit,
          ownedInPantry: owned,
          netQuantityNeeded: netNeeded,
          purchasableQuantity: rounding.quantity,
          purchasableUnit: rounding.unit,
          estimatedCost: estimatedCost,
          isBought: isBought,
          hasUserOverride: hasOverride,
        ),
      );
    }

    // Sort by Category, then by name
    items.sort((a, b) {
      final catComp = a.ingredient.category.compareTo(b.ingredient.category);
      if (catComp != 0) return catComp;
      return a.ingredient.name.compareTo(b.ingredient.name);
    });

    return items;
  }

  PurchasableRounding _computePurchasableUnit(double netQty, String rawUnit) {
    if (rawUnit == 'g') {
      if (netQty >= 1000) {
        // Round to nearest 0.5 kg (e.g. 1100g -> 1.5 kg, 1750g -> 2.0 kg)
        final kg = netQty / 1000.0;
        final roundedKg = (kg * 2).ceil() / 2.0;
        return PurchasableRounding(roundedKg, 'kg');
      } else if (netQty > 500) {
        return const PurchasableRounding(1.0, 'kg');
      } else if (netQty > 250) {
        return const PurchasableRounding(500, 'g');
      } else if (netQty > 100) {
        return const PurchasableRounding(250, 'g');
      } else {
        return PurchasableRounding((netQty / 50).ceil() * 50.0, 'g');
      }
    } else if (rawUnit == 'ml') {
      if (netQty >= 1000) {
        final l = (netQty / 1000.0 * 2).ceil() / 2.0;
        return PurchasableRounding(l, 'L');
      } else if (netQty > 500) {
        return const PurchasableRounding(1.0, 'L');
      } else {
        return const PurchasableRounding(500, 'ml');
      }
    } else if (rawUnit == 'pc') {
      return PurchasableRounding(netQty.ceilToDouble(), 'pc');
    }

    return PurchasableRounding(netQty.ceilToDouble(), rawUnit);
  }
}

class PurchasableRounding {
  final double quantity;
  final String unit;

  const PurchasableRounding(this.quantity, this.unit);
}
