import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/planning_engine.dart';

class RethinkPlanModal extends ConsumerStatefulWidget {
  const RethinkPlanModal({super.key});

  @override
  ConsumerState<RethinkPlanModal> createState() => _RethinkPlanModalState();
}

class _RethinkPlanModalState extends ConsumerState<RethinkPlanModal> {
  RethinkDirective _selectedDirective = RethinkDirective.none;
  MealPlan? _alternatePlan;
  bool _isGenerating = false;

  final List<Map<String, dynamic>> _directives = [
    {
      'directive': RethinkDirective.cheaper,
      'label': 'Cheaper Plan',
      'icon': Icons.savings_outlined,
      'desc': 'Optimizes recipe selection to reduce total ingredient cost',
    },
    {
      'directive': RethinkDirective.healthier,
      'label': 'Higher Protein / Healthier',
      'icon': Icons.fitness_center_outlined,
      'desc': 'Prioritizes protein-dense legumes, paneer, eggs & vegetables',
    },
    {
      'directive': RethinkDirective.fasterCooking,
      'label': 'Faster Prep & Cook',
      'icon': Icons.bolt_outlined,
      'desc': 'Focuses on quick weeknight meals taking under 20 minutes',
    },
    {
      'directive': RethinkDirective.moreIndian,
      'label': 'More Indian Dishes',
      'icon': Icons.restaurant_outlined,
      'desc': 'Increases regional Indian dals, subzis, and rice favorites',
    },
    {
      'directive': RethinkDirective.moreInternational,
      'label': 'More Global Cuisine',
      'icon': Icons.public_outlined,
      'desc': 'Adds pastas, stir-fries, quesadillas, and continental trays',
    },
    {
      'directive': RethinkDirective.moreVariety,
      'label': 'Maximum Variety',
      'icon': Icons.shuffle_outlined,
      'desc': 'Ensures no repeated recipes across the entire plan period',
    },
  ];

  Future<void> _generateAlternate(RethinkDirective directive) async {
    setState(() {
      _selectedDirective = directive;
      _isGenerating = true;
    });

    PlanningEngine? engine = ref.read(planningEngineProvider);
    final constraints = ref.read(userConstraintsProvider);

    // Ensure both recipes and ingredients are loaded (required for pricing/nutrition)
    if (engine == null) {
      await Future.wait([
        ref.read(recipesProvider.future),
        ref.read(ingredientsProvider.future),
      ]);
      engine = ref.read(planningEngineProvider);
    }

    if (engine != null) {
      await Future.delayed(const Duration(milliseconds: 350));
      final alternate = engine.generatePlan(
        constraints: constraints,
        directive: directive,
      );
      if (mounted) {
        setState(() {
          _alternatePlan = alternate;
          _isGenerating = false;
        });
      }
    } else {
      setState(() => _isGenerating = false);
    }
  }

  void _applyAlternatePlan() {
    if (_alternatePlan != null) {
      ref.read(activeMealPlanProvider.notifier).setPlan(_alternatePlan!);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alternate meal plan successfully applied!'),
          backgroundColor: AppTheme.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPlan = ref.watch(activeMealPlanProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer = isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Rethink Meal Plan',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: textPrimary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Select a directional bias to generate an alternate schedule while keeping your core constraints.',
                style: TextStyle(fontSize: 14, color: textSecondary),
              ),
              const SizedBox(height: 20),

              // Directives Grid / List
              Column(
                children: _directives.map((d) {
                  final dir = d['directive'] as RethinkDirective;
                  final isSelected = _selectedDirective == dir;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () => _generateAlternate(dir),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? primaryContainer : surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? primaryColor : borderColor,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              d['icon'] as IconData,
                              color: isSelected ? primaryColor : textSecondary,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d['label'] as String,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected ? primaryColor : textPrimary,
                                    ),
                                  ),
                                  Text(
                                    d['desc'] as String,
                                    style: TextStyle(fontSize: 12, color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              if (_isGenerating)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(color: primaryColor),
                  ),
                )
              else if (_alternatePlan != null && currentPlan != null) ...[
                _buildComparisonCard(currentPlan, _alternatePlan!, isDark, surfaceColor, borderColor, textPrimary, textSecondary),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Keep Current'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _applyAlternatePlan,
                        child: const Text('Apply Alternate'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonCard(
    MealPlan current,
    MealPlan alternate,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    final costDiff = alternate.totalEstimatedCost - current.totalEstimatedCost;
    final currProt = current.averageDailyNutrition.protein;
    final altProt = alternate.averageDailyNutrition.protein;
    final protDiff = altProt - currProt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2826) : AppTheme.bgLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Plan Comparison',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: textPrimary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'Estimated Cost',
                  '₹${alternate.totalEstimatedCost.toStringAsFixed(0)}',
                  costDiff <= 0
                      ? '-₹${costDiff.abs().toStringAsFixed(0)} cheaper'
                      : '+₹${costDiff.toStringAsFixed(0)} higher',
                  costDiff <= 0 ? Colors.green.shade600 : Colors.red.shade400,
                  surfaceColor,
                  borderColor,
                  textPrimary,
                  textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricItem(
                  'Avg Daily Protein',
                  '${altProt.toStringAsFixed(0)}g',
                  protDiff >= 0
                      ? '+${protDiff.toStringAsFixed(0)}g higher'
                      : '${protDiff.toStringAsFixed(0)}g lower',
                  protDiff >= 0 ? Colors.green.shade600 : Colors.orange.shade400,
                  surfaceColor,
                  borderColor,
                  textPrimary,
                  textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(
    String label,
    String value,
    String delta,
    Color deltaColor,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: textSecondary)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary)),
          const SizedBox(height: 2),
          Text(
            delta,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: deltaColor),
          ),
        ],
      ),
    );
  }
}
