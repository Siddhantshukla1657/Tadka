import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/recipe.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';

class MealSwapSheet extends ConsumerStatefulWidget {
  final String mealId;
  final String mealType;
  final String currentRecipeId;

  const MealSwapSheet({
    super.key,
    required this.mealId,
    required this.mealType,
    required this.currentRecipeId,
  });

  @override
  ConsumerState<MealSwapSheet> createState() => _MealSwapSheetState();
}

class _MealSwapSheetState extends ConsumerState<MealSwapSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(recipesProvider);
    final constraints = ref.watch(userConstraintsProvider);
    final planningEngine = ref.watch(planningEngineProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _mealSlotBg(widget.mealType),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_mealSlotIcon(widget.mealType),
                          size: 14, color: _mealSlotColor(widget.mealType)),
                      const SizedBox(width: 5),
                      Text(
                        widget.mealType,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _mealSlotColor(widget.mealType),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Swap Recipe',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: textPrimary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              style: TextStyle(color: textPrimary),
              onChanged: (val) => setState(() => _query = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search recipes...',
                hintStyle: TextStyle(color: textSecondary),
                prefixIcon: Icon(Icons.search, size: 20, color: textSecondary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: primaryColor, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                filled: true,
                fillColor: isDark ? const Color(0xFF1E1C1A) : AppTheme.bgLight,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: recipesAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary)),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (allRecipes) {
                final filtered = allRecipes.where((r) {
                  final mealTypeMatch = r.mealType == widget.mealType;
                  final dietOk =
                      planningEngine?.isEligibleForDiet(r, constraints.dietaryPreference) ??
                          true;
                  final notCurrent = r.id != widget.currentRecipeId;
                  final queryMatch = _query.isEmpty ||
                      r.title.toLowerCase().contains(_query) ||
                      r.cuisine.toLowerCase().contains(_query);
                  return mealTypeMatch && dietOk && notCurrent && queryMatch;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off,
                            size: 48, color: AppTheme.borderLight),
                        const SizedBox(height: 12),
                        Text(
                          'No matching recipes found',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final recipe = filtered[i];
                    return _buildRecipeTile(context, recipe);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeTile(BuildContext context, Recipe recipe) {
    final pricingEngine = ref.watch(pricingEngineProvider);
    final constraints = ref.watch(userConstraintsProvider);
    final cost = pricingEngine.calculateMealCost(
      recipe: recipe,
      servings: constraints.householdSize,
    );
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF262422) : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return InkWell(
      onTap: () {
        ref.read(activeMealPlanProvider.notifier).swapMealRecipe(widget.mealId, recipe);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.swap_horiz, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Swapped to "${recipe.title}"',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: primaryColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.dietColor(recipe.dietType),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.dietBgColor(recipe.dietType),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          recipe.dietType,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.dietColor(recipe.dietType),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${recipe.cuisine} • ${recipe.totalTimeMin} min',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${cost.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: primaryColor,
                  ),
                ),
                Icon(Icons.chevron_right, size: 16, color: textSecondary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _mealSlotColor(String type) {
    switch (type) {
      case 'Breakfast': return Colors.orange.shade800;
      case 'Lunch': return Colors.teal.shade800;
      case 'Dinner': return Colors.indigo.shade800;
      default: return Colors.pink.shade800;
    }
  }

  Color _mealSlotBg(String type) {
    switch (type) {
      case 'Breakfast': return Colors.orange.shade50;
      case 'Lunch': return Colors.teal.shade50;
      case 'Dinner': return Colors.indigo.shade50;
      default: return Colors.pink.shade50;
    }
  }

  IconData _mealSlotIcon(String type) {
    switch (type) {
      case 'Breakfast': return Icons.wb_twilight_rounded;
      case 'Lunch': return Icons.light_mode_rounded;
      case 'Dinner': return Icons.nights_stay_rounded;
      default: return Icons.cookie_outlined;
    }
  }
}
