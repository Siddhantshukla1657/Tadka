import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/grocery_item.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';

class GroceryScreen extends ConsumerStatefulWidget {
  const GroceryScreen({super.key});

  @override
  ConsumerState<GroceryScreen> createState() => _GroceryScreenState();
}

class _GroceryScreenState extends ConsumerState<GroceryScreen> {
  void _showPriceOverrideDialog(BuildContext context, GroceryItem item) {
    final effectivePrice =
        ref.read(pricingEngineProvider).getEffectiveUnitPrice(item.ingredient.id);
    final controller = TextEditingController(
      text: effectivePrice.toStringAsFixed(2),
    );
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceColor,
        title: Text('Override Price for ${item.ingredient.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Default reference price: ₹${item.ingredient.referencePrice.toStringAsFixed(2)} / ${item.ingredient.unit}',
              style: TextStyle(fontSize: 13, color: textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                prefixText: '₹ ',
                suffixText: '/ ${item.ingredient.unit}',
                border: const OutlineInputBorder(),
                helperText: 'Your custom price will be saved locally',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final newPrice = double.tryParse(controller.text);
              if (newPrice != null && newPrice >= 0) {
                ref
                    .read(priceOverridesProvider.notifier)
                    .setOverride(item.ingredient.id, newPrice);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Save Override'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groceryItems = ref.watch(groceryBasketProvider);
    final plan = ref.watch(activeMealPlanProvider);
    final boughtSet = ref.watch(boughtGroceryItemsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;
    final primaryOnContainer = isDark ? AppTheme.primaryLight : AppTheme.primaryDark;

    if (plan == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Grocery Basket'),
          leading: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                )
              : null,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/logo_with_text.png', width: 160),
              const SizedBox(height: 20),
              Text(
                'No Active Meal Plan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Create a meal plan to see your aggregated grocery list.',
                style: TextStyle(color: textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    // Group items by Category
    final Map<String, List<GroceryItem>> grouped = {};
    for (final item in groceryItems) {
      final cat = item.ingredient.category;
      grouped.putIfAbsent(cat, () => []).add(item);
    }

    final totalCost = groceryItems.fold(0.0, (sum, i) => sum + i.estimatedCost);
    final boughtCount =
        groceryItems.where((i) => boughtSet.contains(i.ingredient.id)).length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Grocery Basket'),
        leading: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                )
              : null,
        actions: [
          if (boughtSet.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              tooltip: 'Clear Checked Items',
              onPressed: () {
                ref.read(boughtGroceryItemsProvider.notifier).state = {};
              },
            ),
        ],
      ),
      body: groceryItems.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline, size: 64, color: primaryColor),
                    const SizedBox(height: 16),
                    Text(
                      'Pantry Fully Stocked!',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All required ingredients are already covered by your pantry items.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                // Summary card
                Container(
                  padding: const EdgeInsets.all(16),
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
                            'Estimated Grocery Bill',
                            style: TextStyle(fontSize: 13, color: textSecondary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${totalCost.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$boughtCount of ${groceryItems.length} Bought',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: primaryOnContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Category Grouped List
                ...grouped.entries.map((group) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        child: Text(
                          group.key.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: primaryColor,
                          ),
                        ),
                      ),
                      ...group.value.map((item) {
                        final isChecked = boughtSet.contains(item.ingredient.id);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          elevation: 0,
                          color: surfaceColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: borderColor),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              final set = Set<String>.from(boughtSet);
                              if (isChecked) {
                                set.remove(item.ingredient.id);
                              } else {
                                set.add(item.ingredient.id);
                              }
                              ref.read(boughtGroceryItemsProvider.notifier).state = set;
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: isChecked,
                                    activeColor: primaryColor,
                                    checkColor: Colors.white,
                                    onChanged: (val) {
                                      final set = Set<String>.from(boughtSet);
                                      if (val == true) {
                                        set.add(item.ingredient.id);
                                      } else {
                                        set.remove(item.ingredient.id);
                                      }
                                      ref.read(boughtGroceryItemsProvider.notifier).state = set;
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.ingredient.name,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  decoration: isChecked
                                                      ? TextDecoration.lineThrough
                                                      : null,
                                                  color: isChecked
                                                      ? (isDark ? Colors.grey.shade600 : Colors.grey)
                                                      : textPrimary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (item.hasUserOverride) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 5, vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: isDark ? AppTheme.turmericContainerDark : AppTheme.turmericContainerLight,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  'Custom Price',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: isDark ? AppTheme.turmericLight : AppTheme.turmericDark,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.ownedInPantry > 0
                                              ? 'Need: ${item.netQuantityNeeded.toStringAsFixed(0)} ${item.rawUnit} (${item.ownedInPantry.toStringAsFixed(0)} in pantry)'
                                              : 'Need: ${item.totalRawQuantity.toStringAsFixed(0)} ${item.rawUnit}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: primaryContainer,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'Buy ${item.purchasableQuantity.toStringAsFixed(item.purchasableQuantity % 1 == 0 ? 0 : 1)} ${item.purchasableUnit}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: primaryOnContainer,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      InkWell(
                                        onTap: () => _showPriceOverrideDialog(context, item),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '₹${item.estimatedCost.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: isChecked ? (isDark ? Colors.grey.shade600 : Colors.grey) : primaryColor,
                                              ),
                                            ),
                                            const SizedBox(width: 3),
                                            Icon(
                                              Icons.edit_outlined,
                                              size: 13,
                                              color: isChecked ? (isDark ? Colors.grey.shade600 : Colors.grey) : primaryColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                    ],
                  );
                }),
              ],
            ),
    );
  }
}
