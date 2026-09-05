import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/theme/app_theme.dart';

class ExtendPlanSheet extends StatefulWidget {
  final MealPlan currentPlan;
  final ValueChanged<int> onExtend;

  const ExtendPlanSheet({
    super.key,
    required this.currentPlan,
    required this.onExtend,
  });

  static Future<void> show(
    BuildContext context, {
    required MealPlan currentPlan,
    required ValueChanged<int> onExtend,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExtendPlanSheet(
        currentPlan: currentPlan,
        onExtend: onExtend,
      ),
    );
  }

  @override
  State<ExtendPlanSheet> createState() => _ExtendPlanSheetState();
}

class _ExtendPlanSheetState extends State<ExtendPlanSheet> {
  int _selectedDays = 3;
  bool _isExtending = false;

  final List<int> _presetOptions = [1, 2, 3, 5, 7];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = isDark ? AppTheme.castIron : Colors.white;
    final cardColor = isDark ? AppTheme.castIronCard : const Color(0xFFF9FBF9);
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    final currentDays = widget.currentPlan.durationDays;
    final currentEndDate = widget.currentPlan.startDate.add(Duration(days: currentDays - 1));
    final newStartDate = widget.currentPlan.startDate.add(Duration(days: currentDays));
    final newEndDate = widget.currentPlan.startDate.add(Duration(days: currentDays + _selectedDays - 1));

    final dateFormat = DateFormat('EEE, d MMM');

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.auto_awesome_rounded, color: primaryColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Extend Meal Plan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Keep current $currentDays days & add new days seamlessly',
                      style: TextStyle(
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Quick Presets
          Text(
            'SELECT DURATION TO ADD',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presetOptions.map((days) {
              final isSelected = _selectedDays == days;
              final label = days == 1 ? '+1 Day' : days == 7 ? '+1 Week (7d)' : '+$days Days';
              return ChoiceChip(
                label: Text(label),
                selected: isSelected,
                selectedColor: primaryColor,
                backgroundColor: isDark ? AppTheme.castIronCard : Colors.white,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight),
                ),
                side: BorderSide(
                  color: isSelected ? primaryColor : borderColor,
                  width: isSelected ? 1.5 : 1,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _selectedDays = days);
                  }
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          // Stepper for custom days
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, size: 18, color: primaryColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Or fine-tune days:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  color: _selectedDays > 1 ? primaryColor : textSecondary.withValues(alpha: 0.4),
                  visualDensity: VisualDensity.compact,
                  onPressed: _selectedDays > 1
                      ? () => setState(() => _selectedDays--)
                      : null,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_selectedDays ${_selectedDays == 1 ? 'day' : 'days'}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: primaryColor,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: _selectedDays < 14 ? primaryColor : textSecondary.withValues(alpha: 0.4),
                  visualDensity: VisualDensity.compact,
                  onPressed: _selectedDays < 14
                      ? () => setState(() => _selectedDays++)
                      : null,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Continuity guarantee card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 16, color: primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      'Zero-Loss Continuity Guarantee',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF2E7D32)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Days 1–$currentDays (through ${dateFormat.format(currentEndDate)}) are fully preserved with all custom edits.',
                        style: TextStyle(fontSize: 11, color: textPrimary, height: 1.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.add_circle_rounded, size: 15, color: primaryColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Days ${currentDays + 1}–${currentDays + _selectedDays} (${dateFormat.format(newStartDate)} – ${dateFormat.format(newEndDate)}) will be added with fresh variety without repeating dishes.',
                        style: TextStyle(fontSize: 11, color: textPrimary, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Confirm Button
          ElevatedButton.icon(
            onPressed: _isExtending
                ? null
                : () async {
                    setState(() => _isExtending = true);
                    widget.onExtend(_selectedDays);
                    Navigator.of(context).pop();
                  },
            icon: _isExtending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.add_rounded, size: 20),
            label: Text(
              _isExtending
                  ? 'Adding Days...'
                  : 'Add $_selectedDays ${_selectedDays == 1 ? 'Day' : 'Days'} to Plan (${currentDays + _selectedDays} Days Total)',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
