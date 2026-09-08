import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/models/recipe.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';

const _kMealTypes = ['Breakfast', 'Lunch', 'Snack', 'Dinner'];

/// Bottom sheet that lets the user pick a calendar date and meal slot,
/// then adds [recipe] to an existing plan (or creates a new 1-day plan).
class AddToPlanSheet extends ConsumerStatefulWidget {
  final Recipe recipe;

  const AddToPlanSheet({super.key, required this.recipe});

  @override
  ConsumerState<AddToPlanSheet> createState() => _AddToPlanSheetState();
}

class _AddToPlanSheetState extends ConsumerState<AddToPlanSheet> {
  DateTime _calendarMonth =
      DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDate;
  bool _isAdding = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary =
        isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary =
        isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;
    final primaryContainer =
        isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer;

    final datePlanMap =
        ref.watch(allMealPlansProvider.notifier).dateToplanMap;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add to Meal Plan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        widget.recipe.title,
                        style: TextStyle(fontSize: 13, color: textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),

          // Body: calendar → slot picker
          Expanded(
            child: _selectedDate == null
                ? _buildCalendar(
                    datePlanMap: datePlanMap,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    primaryColor: primaryColor,
                    primaryContainer: primaryContainer,
                    borderColor: borderColor,
                    isDark: isDark,
                  )
                : _buildSlotPicker(
                    existingPlan: datePlanMap[_selectedDate],
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    primaryColor: primaryColor,
                    primaryContainer: primaryContainer,
                    borderColor: borderColor,
                    isDark: isDark,
                    surfaceColor: surfaceColor,
                  ),
          ),
        ],
      ),
    );
  }

  // ── Calendar ──────────────────────────────────────────────────────────────

  Widget _buildCalendar({
    required Map<DateTime, MealPlan> datePlanMap,
    required Color textPrimary,
    required Color textSecondary,
    required Color primaryColor,
    required Color primaryContainer,
    required Color borderColor,
    required bool isDark,
  }) {
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    final firstDayOfMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final startOffset = (firstDayOfMonth.weekday - 1) % 7;
    final gridStart = firstDayOfMonth.subtract(Duration(days: startOffset));
    final gridDays =
        List.generate(42, (i) => gridStart.add(Duration(days: i)));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left, color: textPrimary),
                onPressed: () => setState(() {
                  _calendarMonth = DateTime(
                      _calendarMonth.year, _calendarMonth.month - 1);
                }),
              ),
              Text(
                DateFormat('MMMM yyyy').format(_calendarMonth),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right, color: textPrimary),
                onPressed: () => setState(() {
                  _calendarMonth = DateTime(
                      _calendarMonth.year, _calendarMonth.month + 1);
                }),
              ),
            ],
          ),

          // Day-of-week headers
          Row(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((d) => Expanded(
                      child: Center(
                        child: Text(d,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: textSecondary,
                            )),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 6),

          // 6×7 grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemCount: 42,
            itemBuilder: (_, i) {
              final day = gridDays[i];
              final dayOnly = DateTime(day.year, day.month, day.day);
              final isCurrentMonth = day.month == _calendarMonth.month;
              final isPast = dayOnly.isBefore(todayDay);
              final isToday = dayOnly == todayDay;
              final hasPlan = datePlanMap.containsKey(dayOnly);
              final isSelectable = !isPast || isToday;

              Color textColor;
              if (!isSelectable) {
                textColor = textSecondary.withValues(alpha: 0.28);
              } else if (!isCurrentMonth) {
                textColor = textSecondary.withValues(alpha: 0.5);
              } else if (isToday) {
                textColor = primaryColor;
              } else {
                textColor = textPrimary;
              }

              return GestureDetector(
                onTap: isSelectable
                    ? () => setState(() => _selectedDate = dayOnly)
                    : null,
                child: Container(
                  margin: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: isToday ? primaryColor.withValues(alpha: 0.12) : null,
                    borderRadius: BorderRadius.circular(8),
                    border: isToday
                        ? Border.all(color: primaryColor, width: 1.5)
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isToday
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                      if (hasPlan && isSelectable)
                        Positioned(
                          bottom: 3,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: primaryColor, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('Has a plan',
                  style: TextStyle(fontSize: 12, color: textSecondary)),
              const SizedBox(width: 20),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  border: Border.all(color: primaryColor, width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: Text('1',
                      style: TextStyle(
                          fontSize: 9,
                          color: primaryColor,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 6),
              Text('Today',
                  style: TextStyle(fontSize: 12, color: textSecondary)),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'Tap a date to add "${widget.recipe.title}"',
              style: TextStyle(fontSize: 12, color: textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  // ── Slot picker ───────────────────────────────────────────────────────────

  Widget _buildSlotPicker({
    required MealPlan? existingPlan,
    required Color textPrimary,
    required Color textSecondary,
    required Color primaryColor,
    required Color primaryContainer,
    required Color borderColor,
    required bool isDark,
    required Color surfaceColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Back + date
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new,
                  size: 18, color: textPrimary),
              onPressed: () => setState(() => _selectedDate = null),
            ),
            Text(
              DateFormat('EEEE, d MMM').format(_selectedDate!),
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary),
            ),
          ],
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            existingPlan != null
                ? 'This day has meals — swap a slot or add alongside:'
                : 'No plan yet — pick a slot to create one:',
            style: TextStyle(fontSize: 13, color: textSecondary),
          ),
        ),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: _kMealTypes.map((mealType) {
              PlannedMeal? existingMeal;
              if (existingPlan != null) {
                final planStart = DateTime(
                  existingPlan.startDate.year,
                  existingPlan.startDate.month,
                  existingPlan.startDate.day,
                );
                final dayIndex =
                    _selectedDate!.difference(planStart).inDays;
                final hits = existingPlan.meals
                    .where((m) =>
                        m.dayIndex == dayIndex && m.mealType == mealType)
                    .toList();
                if (hits.isNotEmpty) existingMeal = hits.first;
              }

              return _buildSlotCard(
                mealType: mealType,
                existingMeal: existingMeal,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                primaryColor: primaryColor,
                primaryContainer: primaryContainer,
                borderColor: borderColor,
                surfaceColor: surfaceColor,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotCard({
    required String mealType,
    required PlannedMeal? existingMeal,
    required Color textPrimary,
    required Color textSecondary,
    required Color primaryColor,
    required Color primaryContainer,
    required Color borderColor,
    required Color surfaceColor,
  }) {
    const mealIcons = {
      'Breakfast': Icons.wb_sunny_outlined,
      'Lunch': Icons.restaurant_outlined,
      'Snack': Icons.local_cafe_outlined,
      'Dinner': Icons.nightlight_round,
    };

    final isOccupied = existingMeal != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                mealIcons[mealType] ?? Icons.food_bank_outlined,
                color: primaryColor,
                size: 20,
              ),
            ),
            title: Text(mealType,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    fontSize: 15)),
            subtitle: isOccupied
                ? Text(
                    existingMeal.recipe.title,
                    style: TextStyle(color: textSecondary, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  )
                : Text('Empty slot',
                    style: TextStyle(
                        color: textSecondary.withValues(alpha: 0.55),
                        fontSize: 12)),
            trailing: isOccupied
                ? null
                : _isAdding
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child:
                            CircularProgressIndicator(strokeWidth: 2))
                    : ElevatedButton(
                        onPressed: () => _commit(mealType: mealType),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        child: const Text('Add'),
                      ),
          ),

          // Occupied: Swap | Add alongside
          if (isOccupied)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.swap_horiz, size: 16),
                      label: const Text('Swap'),
                      onPressed: _isAdding
                          ? null
                          : () => _commit(
                                mealType: mealType,
                                replaceMealId: existingMeal.id,
                              ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: BorderSide(color: primaryColor),
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add alongside'),
                      onPressed: _isAdding
                          ? null
                          : () => _commit(mealType: mealType),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        textStyle: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ── Action ────────────────────────────────────────────────────────────────

  Future<void> _commit({required String mealType, String? replaceMealId}) async {
    if (_isAdding || _selectedDate == null) return;
    setState(() => _isAdding = true);
    try {
      await ref.read(allMealPlansProvider.notifier).addRecipeToSlot(
            recipe: widget.recipe,
            date: _selectedDate!,
            mealType: mealType,
            replaceMealId: replaceMealId,
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              replaceMealId != null
                  ? '${widget.recipe.title} swapped into $mealType ✓'
                  : '${widget.recipe.title} added to $mealType ✓',
            ),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(12),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }
}
