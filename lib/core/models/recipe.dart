import 'dart:convert';

class RecipeIngredient {
  final String ingredientId;
  final double quantity;
  final String unit;
  final bool optional;

  const RecipeIngredient({
    required this.ingredientId,
    required this.quantity,
    required this.unit,
    this.optional = false,
  });

  RecipeIngredient copyWith({
    String? ingredientId,
    double? quantity,
    String? unit,
    bool? optional,
  }) {
    return RecipeIngredient(
      ingredientId: ingredientId ?? this.ingredientId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      optional: optional ?? this.optional,
    );
  }

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      ingredientId: json['id'] as String,
      quantity: (json['qty'] as num).toDouble(),
      unit: json['unit'] as String,
      optional: json['optional'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': ingredientId,
      'qty': quantity,
      'unit': unit,
      'optional': optional,
    };
  }
}

class RecipeStep {
  final int step;
  final String instruction;
  final int timerSec;

  const RecipeStep({
    required this.step,
    required this.instruction,
    this.timerSec = 0,
  });

  factory RecipeStep.fromJson(Map<String, dynamic> json) {
    return RecipeStep(
      step: json['step'] as int,
      instruction: json['instruction'] as String,
      timerSec: json['timer_sec'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'step': step,
      'instruction': instruction,
      'timer_sec': timerSec,
    };
  }
}

class Recipe {
  final String id;
  final String title;
  final String description;
  final String cuisine; // Indian, International
  final String region;
  final String mealType; // Breakfast, Lunch, Dinner, Snack
  final String dietType; // Vegetarian, Vegan, Non-Veg, Eggetarian
  final int baseServings;
  final int prepMin;
  final int cookMin;
  final List<String> appliances;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;

  const Recipe({
    required this.id,
    required this.title,
    required this.description,
    required this.cuisine,
    required this.region,
    required this.mealType,
    required this.dietType,
    required this.baseServings,
    required this.prepMin,
    required this.cookMin,
    required this.appliances,
    required this.ingredients,
    required this.steps,
  });

  int get totalTimeMin => prepMin + cookMin;

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      cuisine: json['cuisine'] as String,
      region: json['region'] as String? ?? '',
      mealType: json['meal_type'] as String,
      dietType: json['diet_type'] as String,
      baseServings: json['base_servings'] as int? ?? 2,
      prepMin: json['prep_min'] as int? ?? 10,
      cookMin: json['cook_min'] as int? ?? 20,
      appliances: (json['appliances'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          ['Stovetop'],
      ingredients: (json['ingredients'] as List<dynamic>)
          .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
          .toList(),
      steps: (json['steps'] as List<dynamic>)
          .map((e) => RecipeStep.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'cuisine': cuisine,
      'region': region,
      'meal_type': mealType,
      'diet_type': dietType,
      'base_servings': baseServings,
      'prep_min': prepMin,
      'cook_min': cookMin,
      'appliances': jsonEncode(appliances),
      'ingredients': jsonEncode(ingredients.map((e) => e.toJson()).toList()),
      'steps': jsonEncode(steps.map((e) => e.toJson()).toList()),
    };
  }

  factory Recipe.fromMap(Map<String, dynamic> map) {
    return Recipe(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      cuisine: map['cuisine'] as String,
      region: map['region'] as String? ?? '',
      mealType: map['meal_type'] as String,
      dietType: map['diet_type'] as String,
      baseServings: map['base_servings'] as int,
      prepMin: map['prep_min'] as int,
      cookMin: map['cook_min'] as int,
      appliances: (jsonDecode(map['appliances'] as String) as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      ingredients: (jsonDecode(map['ingredients'] as String) as List<dynamic>)
          .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
          .toList(),
      steps: (jsonDecode(map['steps'] as String) as List<dynamic>)
          .map((e) => RecipeStep.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
