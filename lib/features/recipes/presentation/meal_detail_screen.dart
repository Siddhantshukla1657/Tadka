import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/models/recipe.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../cooking/presentation/cooking_mode_screen.dart';
import '../../planning/presentation/add_to_plan_sheet.dart';

/// Splits a long recipe step instruction into sentence-sized sub-steps.
/// Returns the original in a list if it's already short or has multiple
/// clear sentences split by '. ' delimiters.
List<String> _splitInstruction(String raw) {
  // Normalize: trim extra whitespace runs
  final normalized = raw.replaceAll(RegExp(r'  +'), ' ').trim();
  if (normalized.length < 120) return [normalized];

  // Split on sentence boundaries ('. ', '! ', '? ')
  final parts = normalized
      .split(RegExp(r'(?<=[\.!?])\s+(?=[A-Z\u0900-\u097F])')) 
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  if (parts.length <= 1) return [normalized];
  return parts;
}

class MealDetailScreen extends ConsumerStatefulWidget {
  final String? mealId;
  final Recipe? recipe;

  const MealDetailScreen({
    super.key,
    this.mealId,
    this.recipe,
  }) : assert(mealId != null || recipe != null, 'Either mealId or recipe must be provided');

  @override
  ConsumerState<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends ConsumerState<MealDetailScreen> {
  PlannedMeal? _findMeal(MealPlan? plan) {
    if (widget.mealId != null && plan != null) {
      try {
        return plan.meals.firstWhere((m) => m.id == widget.mealId);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  void _showQuantityEditDialog(
    BuildContext context,
    String ingredientId,
    String ingredientName,
    double currentQty,
    String unit,
  ) {
    final controller = TextEditingController(text: currentQty.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Adjust $ingredientName'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter new quantity in $unit:'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                suffixText: unit,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newQty = double.tryParse(controller.text);
              if (newQty != null && newQty > 0 && widget.mealId != null) {
                ref
                    .read(activeMealPlanProvider.notifier)
                    .updateIngredientQuantity(widget.mealId!, ingredientId, newQty);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showSwapRecipeDialog(BuildContext context, PlannedMeal meal) {
    final allRecipes = ref.read(recipesProvider).value ?? [];
    final candidates = allRecipes
        .where((r) => r.mealType == meal.mealType && r.id != meal.recipe.id)
        .toList();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.85,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Swap ${meal.recipe.title}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose an alternative ${meal.mealType} dish:',
                style: TextStyle(color: textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: candidates.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: borderColor),
                  itemBuilder: (_, idx) {
                    final cand = candidates[idx];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(cand.title, style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary)),
                      subtitle: Text(
                        '${cand.cuisine} · ${cand.totalTimeMin} mins · ${cand.dietType}',
                        style: TextStyle(color: textSecondary),
                      ),
                      trailing: Icon(Icons.swap_horiz, color: primaryColor),
                      onTap: () {
                        ref
                            .read(activeMealPlanProvider.notifier)
                            .swapMealRecipe(meal.id, cand);
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Swapped with ${cand.title}!'),
                            backgroundColor: primaryColor,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(activeMealPlanProvider);
    final meal = _findMeal(plan);
    final ingredientsAsync = ref.watch(ingredientsProvider);
    final ingredientMap = ref.watch(ingredientMapProvider);
    final pricing = ref.watch(pricingEngineProvider);

    final recipe = meal?.recipe ?? widget.recipe;
    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Recipe Detail'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: const Center(child: Text('Recipe not found')),
      );
    }

    // Show loading spinner while ingredients are still being fetched
    // (pricing & nutrition would be 0 without ingredient data)
    final isIngredientsLoading = ingredientsAsync.isLoading ||
        (ingredientsAsync.hasValue && ingredientMap.isEmpty && !ingredientsAsync.hasError);
    if (isIngredientsLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(recipe.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading recipe data...'),
            ],
          ),
        ),
      );
    }

    final int servings = meal?.servings ?? recipe.baseServings;
    final servingScale =
        recipe.baseServings > 0 ? servings / recipe.baseServings : 1.0;
    final nutritionEngine = ref.watch(nutritionEngineProvider);
    final customQuantities = meal?.customQuantities ?? <String, double>{};

    // Always recalculate live from reactive engines — cached values are 0 when
    // ingredients hadn't finished loading at plan-generation time.
    final estimatedCost = pricing.calculateMealCost(
      recipe: recipe,
      servings: servings,
      customQuantities: customQuantities,
    );
    final nutrition = nutritionEngine.calculateMealNutrition(
      recipe: recipe,
      servings: servings,
      customQuantities: customQuantities,
    );

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(recipe.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (meal != null)
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: 'Swap with another dish',
              onPressed: () => _showSwapRecipeDialog(context, meal),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          recipe.cuisine,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppTheme.buildDietBadge(
                        recipe.dietType,
                        isDark: isDark,
                        fontSize: 12,
                        iconSize: 13,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const Spacer(),
                      Icon(Icons.schedule, size: 16, color: textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${recipe.totalTimeMin} mins',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    recipe.title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  if (recipe.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      recipe.description,
                      style: TextStyle(fontSize: 13, color: textSecondary),
                    ),
                  ],
                  if (recipe.appliances.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      children: recipe.appliances.map((app) {
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: isDark ? const Color(0xFF2A2826) : Colors.grey.shade100,
                          side: BorderSide.none,
                          avatar: Icon(Icons.kitchen, size: 14, color: textSecondary),
                          label: Text(app, style: TextStyle(fontSize: 11, color: textPrimary)),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Servings & Cost Section
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Servings to Cook',
                        style: TextStyle(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            color: primaryColor,
                            onPressed: (meal != null && meal.servings > 1)
                                ? () => ref
                                    .read(activeMealPlanProvider.notifier)
                                    .updateMealServings(meal.id, meal.servings - 1)
                                : null,
                          ),
                          Text(
                            '$servings',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textPrimary),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            color: primaryColor,
                            onPressed: (meal != null)
                                ? () => ref
                                    .read(activeMealPlanProvider.notifier)
                                    .updateMealServings(meal.id, meal.servings + 1)
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Estimated Cost',
                        style: TextStyle(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${estimatedCost.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                        ),
                      ),
                      Text(
                        '₹${(estimatedCost / servings).toStringAsFixed(0)} / person',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Nutrition Breakdown
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nutrition (Total for Meal)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMacroColumn('Calories', nutrition.calories.toStringAsFixed(0), 'kcal', textPrimary, textSecondary),
                      _buildMacroColumn('Protein', nutrition.protein.toStringAsFixed(1), 'g', AppTheme.proteinColor, textSecondary),
                      _buildMacroColumn('Carbs', nutrition.carbs.toStringAsFixed(1), 'g', AppTheme.carbColor, textSecondary),
                      _buildMacroColumn('Fat', nutrition.fat.toStringAsFixed(1), 'g', AppTheme.fatColor, textSecondary),
                      _buildMacroColumn('Fiber', nutrition.fiber.toStringAsFixed(1), 'g', AppTheme.fiberColor, textSecondary),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Ingredients Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ingredients Required',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
                ),
                if (meal != null)
                  Text(
                    'Tap item to adjust',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recipe.ingredients.length,
              itemBuilder: (context, idx) {
                final recIng = recipe.ingredients[idx];
                final ing = ingredientMap[recIng.ingredientId];
                final isCustom = customQuantities.containsKey(recIng.ingredientId);
                final currentQty = customQuantities[recIng.ingredientId] ??
                    (recIng.quantity * servingScale);
                final unitPrice = pricing.getEffectiveUnitPrice(recIng.ingredientId);
                final itemCost = unitPrice * currentQty;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: borderColor),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Row(
                      children: [
                        Text(
                          ing?.name ?? recIng.ingredientId,
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textPrimary),
                        ),
                        if (isCustom) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF3E2F1F) : AppTheme.accentContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Custom',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xFFFFB74D) : AppTheme.accentDark,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '₹${itemCost.toStringAsFixed(0)} (₹${unitPrice.toStringAsFixed(1)} / ${ing?.unit ?? recIng.unit})',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    trailing: Text(
                      '${currentQty.toStringAsFixed(0)} ${ing?.unit ?? recIng.unit}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textPrimary),
                    ),
                    onTap: meal != null
                        ? () => _showQuantityEditDialog(
                              context,
                              recIng.ingredientId,
                              ing?.name ?? recIng.ingredientId,
                              currentQty,
                              ing?.unit ?? recIng.unit,
                            )
                        : null,
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // Instructions Preview
            Text(
              'Cooking Steps',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recipe.steps.length,
              itemBuilder: (context, idx) {
                final step = recipe.steps[idx];
                final subSteps = _splitInstruction(step.instruction);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: borderColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: primaryContainer,
                          child: Text(
                            '${step.step}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (subSteps.length == 1)
                                Text(
                                  subSteps.first,
                                  style: TextStyle(fontSize: 14, height: 1.45, color: textPrimary),
                                )
                              else
                                ...subSteps.map(
                                  (sentence) => Padding(
                                    padding: const EdgeInsets.only(bottom: 5.0),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(top: 5, right: 6),
                                          child: Icon(
                                            Icons.fiber_manual_record,
                                            size: 7,
                                            color: primaryColor,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            sentence,
                                            style: TextStyle(fontSize: 14, height: 1.45, color: textPrimary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (step.timerSec > 0) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.timer, size: 14, color: AppTheme.accent),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${(step.timerSec / 60).round()} min timer',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? const Color(0xFFFFB74D) : AppTheme.accentDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        decoration: BoxDecoration(
          color: surfaceColor,
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              // ── Add to Plan ──────────────────────────────────────────
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: const Text('Add to Plan'),
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => AddToPlanSheet(recipe: recipe),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: BorderSide(color: primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // ── Start Cooking ─────────────────────────────────────────
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Start Cooking'),
                  onPressed: () {
                    ref.read(activeCookingRecipeProvider.notifier).state =
                        recipe;
                    ref
                        .read(activeCookingStepIndexProvider.notifier)
                        .state = 0;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CookingModeScreen(recipe: recipe),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMacroColumn(String label, String value, String unit, Color color, Color labelColor) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color),
        ),
        Text(
          unit,
          style: TextStyle(fontSize: 10, color: labelColor),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: labelColor),
        ),
      ],
    );
  }
}
