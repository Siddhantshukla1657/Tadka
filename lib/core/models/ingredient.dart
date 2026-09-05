class Ingredient {
  final String id;
  final String name;
  final String category; // Vegetables, Dairy, Meat, Grains, Pantry
  final String unit; // g, ml, pc
  final double referencePrice; // price per unit (INR)
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final double fiberPer100g;

  const Ingredient({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.referencePrice,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    required this.fiberPer100g,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'Pantry',
      unit: json['unit'] as String? ?? 'g',
      referencePrice: (json['price'] as num?)?.toDouble() ?? 0.05,
      caloriesPer100g: (json['cal'] as num?)?.toDouble() ?? 0.0,
      proteinPer100g: (json['prot'] as num?)?.toDouble() ?? 0.0,
      carbsPer100g: (json['carb'] as num?)?.toDouble() ?? 0.0,
      fatPer100g: (json['fat'] as num?)?.toDouble() ?? 0.0,
      fiberPer100g: (json['fib'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'unit': unit,
      'reference_price': referencePrice,
      'calories_per_100g': caloriesPer100g,
      'protein_per_100g': proteinPer100g,
      'carbs_per_100g': carbsPer100g,
      'fat_per_100g': fatPer100g,
      'fiber_per_100g': fiberPer100g,
    };
  }

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    return Ingredient(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      unit: map['unit'] as String,
      referencePrice: (map['reference_price'] as num).toDouble(),
      caloriesPer100g: (map['calories_per_100g'] as num).toDouble(),
      proteinPer100g: (map['protein_per_100g'] as num).toDouble(),
      carbsPer100g: (map['carbs_per_100g'] as num).toDouble(),
      fatPer100g: (map['fat_per_100g'] as num).toDouble(),
      fiberPer100g: (map['fiber_per_100g'] as num).toDouble(),
    );
  }
}
