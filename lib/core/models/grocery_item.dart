import 'ingredient.dart';

class GroceryItem {
  final Ingredient ingredient;
  final double totalRawQuantity;
  final String rawUnit;
  final double ownedInPantry;
  final double netQuantityNeeded;
  final double purchasableQuantity;
  final String purchasableUnit;
  final double estimatedCost;
  final bool isBought;
  final bool hasUserOverride;

  const GroceryItem({
    required this.ingredient,
    required this.totalRawQuantity,
    required this.rawUnit,
    this.ownedInPantry = 0.0,
    required this.netQuantityNeeded,
    required this.purchasableQuantity,
    required this.purchasableUnit,
    required this.estimatedCost,
    this.isBought = false,
    this.hasUserOverride = false,
  });

  GroceryItem copyWith({
    Ingredient? ingredient,
    double? totalRawQuantity,
    String? rawUnit,
    double? ownedInPantry,
    double? netQuantityNeeded,
    double? purchasableQuantity,
    String? purchasableUnit,
    double? estimatedCost,
    bool? isBought,
    bool? hasUserOverride,
  }) {
    return GroceryItem(
      ingredient: ingredient ?? this.ingredient,
      totalRawQuantity: totalRawQuantity ?? this.totalRawQuantity,
      rawUnit: rawUnit ?? this.rawUnit,
      ownedInPantry: ownedInPantry ?? this.ownedInPantry,
      netQuantityNeeded: netQuantityNeeded ?? this.netQuantityNeeded,
      purchasableQuantity: purchasableQuantity ?? this.purchasableQuantity,
      purchasableUnit: purchasableUnit ?? this.purchasableUnit,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      isBought: isBought ?? this.isBought,
      hasUserOverride: hasUserOverride ?? this.hasUserOverride,
    );
  }
}
