import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/recipe.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import 'meal_detail_screen.dart';

class RecipeExplorerScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const RecipeExplorerScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<RecipeExplorerScreen> createState() => _RecipeExplorerScreenState();
}

class _RecipeExplorerScreenState extends ConsumerState<RecipeExplorerScreen> {
  String _searchQuery = '';
  String _selectedCuisine = 'All';
  String _selectedDiet = 'All';
  String _selectedMealType = 'All';

  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(recipesProvider);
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
        title: const Text('Recipe Explorer'),
        leading: widget.showBackButton || Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: textPrimary),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
              decoration: InputDecoration(
                hintText: 'Search 6,000+ Indian & Global recipes...',
                hintStyle: TextStyle(color: textSecondary),
                prefixIcon: Icon(Icons.search, color: textSecondary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: surfaceColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: primaryColor, width: 1.5),
                ),
              ),
            ),
          ),

          // Horizontal Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                // Cuisine dropdown / chips
                _buildFilterChip(
                  context,
                  'Cuisine',
                  _selectedCuisine,
                  ['All', 'Indian', 'International'],
                  (v) => setState(() => _selectedCuisine = v),
                  surfaceColor,
                  borderColor,
                  textPrimary,
                  textSecondary,
                  primaryColor,
                  primaryContainer,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  'Diet',
                  _selectedDiet,
                  ['All', 'Vegetarian', 'Vegan', 'Non-Veg', 'Eggetarian'],
                  (v) => setState(() => _selectedDiet = v),
                  surfaceColor,
                  borderColor,
                  textPrimary,
                  textSecondary,
                  primaryColor,
                  primaryContainer,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  'Meal',
                  _selectedMealType,
                  ['All', 'Breakfast', 'Lunch', 'Dinner', 'Snack'],
                  (v) => setState(() => _selectedMealType = v),
                  surfaceColor,
                  borderColor,
                  textPrimary,
                  textSecondary,
                  primaryColor,
                  primaryContainer,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Recipe List
          Expanded(
            child: recipesAsync.when(
              data: (allRecipes) {
                final filtered = allRecipes.where((r) {
                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery.toLowerCase();
                    final titleMatch = r.title.toLowerCase().contains(q);
                    final regionMatch = r.region.toLowerCase().contains(q);
                    final descMatch = r.description.toLowerCase().contains(q);
                    if (!titleMatch && !regionMatch && !descMatch) return false;
                  }
                  if (_selectedCuisine != 'All' && r.cuisine != _selectedCuisine) {
                    return false;
                  }
                  if (_selectedDiet != 'All' && r.dietType != _selectedDiet) {
                    return false;
                  }
                  if (_selectedMealType != 'All' && r.mealType != _selectedMealType) {
                    return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off, size: 56, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text(
                          'No matching recipes found',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Try adjusting your search query or filters',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, idx) {
                    final recipe = filtered[idx];
                    return _buildRecipeCard(
                      ctx,
                      recipe,
                      surfaceColor,
                      borderColor,
                      textPrimary,
                      textSecondary,
                      primaryColor,
                      primaryContainer,
                      isDark,
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading recipes: $err')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    String label,
    String selected,
    List<String> options,
    ValueChanged<String> onSelected,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    Color primaryColor,
    Color primaryContainer,
  ) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      color: surfaceColor,
      itemBuilder: (ctx) => options.map((opt) {
        return PopupMenuItem<String>(
          value: opt,
          child: Row(
            children: [
              if (opt == selected)
                Icon(Icons.check, size: 18, color: primaryColor)
              else
                const SizedBox(width: 18),
              const SizedBox(width: 8),
              Text(
                opt,
                style: TextStyle(
                  color: opt == selected ? primaryColor : textPrimary,
                  fontWeight: opt == selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      child: Chip(
        backgroundColor: selected == 'All' ? surfaceColor : primaryContainer,
        side: BorderSide(color: selected == 'All' ? borderColor : primaryColor),
        label: Text(
          selected == 'All' ? label : '$label: $selected',
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected == 'All' ? FontWeight.w500 : FontWeight.w700,
            color: selected == 'All' ? textPrimary : primaryColor,
          ),
        ),
        avatar: Icon(
          Icons.arrow_drop_down,
          size: 18,
          color: selected == 'All' ? textSecondary : primaryColor,
        ),
      ),
    );
  }

  Widget _buildRecipeCard(
    BuildContext context,
    Recipe recipe,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    Color primaryColor,
    Color primaryContainer,
    bool isDark,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MealDetailScreen(recipe: recipe),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: primaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      recipe.cuisine,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: recipe.dietType == 'Non-Veg'
                          ? (isDark ? const Color(0xFF3E1F1F) : Colors.red.shade50)
                          : (isDark ? const Color(0xFF1B3B1E) : Colors.green.shade50),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      recipe.dietType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: recipe.dietType == 'Non-Veg'
                            ? (isDark ? const Color(0xFFFF8A80) : Colors.red.shade700)
                            : (isDark ? AppTheme.primaryLight : Colors.green.shade700),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.schedule, size: 14, color: textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${recipe.totalTimeMin}m',
                    style: TextStyle(fontSize: 12, color: textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                recipe.title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary),
              ),
              if (recipe.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  recipe.description,
                  style: TextStyle(fontSize: 12, color: textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${recipe.ingredients.length} ingredients · ${recipe.steps.length} steps',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                  Row(
                    children: [
                      Text(
                        'View Recipe',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryColor),
                      ),
                      Icon(Icons.chevron_right, size: 16, color: primaryColor),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
