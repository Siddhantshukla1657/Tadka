class UserConstraints {
  final int planDurationDays;
  final double budget;
  final int householdSize;
  final String dietaryPreference; // Vegetarian, Vegan, Non-Veg, Eggetarian, Mixed
  final String cuisinePreference; // Indian, International, Both
  final double cuisineIndianRatio; // 0.0 (all intl) to 1.0 (all indian), 0.5 default
  final List<String> appliancesOwned;
  final String nutritionTarget; // Balanced, High Protein, Low Carb, Calorie Deficit
  final Map<String, double> pantryItems; // ingredientId -> owned quantity
  final String currency; // ₹ or $

  const UserConstraints({
    this.planDurationDays = 7,
    this.budget = 2500.0,
    this.householdSize = 2,
    this.dietaryPreference = 'Vegetarian',
    this.cuisinePreference = 'Both',
    this.cuisineIndianRatio = 0.6,
    this.appliancesOwned = const ['Stovetop', 'Pressure Cooker', 'Blender'],
    this.nutritionTarget = 'Balanced',
    this.pantryItems = const {},
    this.currency = '₹',
  });

  UserConstraints copyWith({
    int? planDurationDays,
    double? budget,
    int? householdSize,
    String? dietaryPreference,
    String? cuisinePreference,
    double? cuisineIndianRatio,
    List<String>? appliancesOwned,
    String? nutritionTarget,
    Map<String, double>? pantryItems,
    String? currency,
  }) {
    return UserConstraints(
      planDurationDays: planDurationDays ?? this.planDurationDays,
      budget: budget ?? this.budget,
      householdSize: householdSize ?? this.householdSize,
      dietaryPreference: dietaryPreference ?? this.dietaryPreference,
      cuisinePreference: cuisinePreference ?? this.cuisinePreference,
      cuisineIndianRatio: cuisineIndianRatio ?? this.cuisineIndianRatio,
      appliancesOwned: appliancesOwned ?? this.appliancesOwned,
      nutritionTarget: nutritionTarget ?? this.nutritionTarget,
      pantryItems: pantryItems ?? this.pantryItems,
      currency: currency ?? this.currency,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plan_duration_days': planDurationDays,
      'budget': budget,
      'household_size': householdSize,
      'dietary_preference': dietaryPreference,
      'cuisine_preference': cuisinePreference,
      'cuisine_indian_ratio': cuisineIndianRatio,
      'appliances_owned': appliancesOwned,
      'nutrition_target': nutritionTarget,
      'pantry_items': pantryItems,
      'currency': currency,
    };
  }

  factory UserConstraints.fromJson(Map<String, dynamic> json) {
    return UserConstraints(
      planDurationDays: json['plan_duration_days'] as int? ?? 7,
      budget: (json['budget'] as num?)?.toDouble() ?? 2500.0,
      householdSize: json['household_size'] as int? ?? 2,
      dietaryPreference: json['dietary_preference'] as String? ?? 'Vegetarian',
      cuisinePreference: json['cuisine_preference'] as String? ?? 'Both',
      cuisineIndianRatio: (json['cuisine_indian_ratio'] as num?)?.toDouble() ?? 0.6,
      appliancesOwned: (json['appliances_owned'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          ['Stovetop', 'Pressure Cooker'],
      nutritionTarget: json['nutrition_target'] as String? ?? 'Balanced',
      pantryItems: (json['pantry_items'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
          ) ??
          {},
      currency: json['currency'] as String? ?? '₹',
    );
  }
}
