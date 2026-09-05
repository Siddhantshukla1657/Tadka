import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/meal_plan.dart';
import '../../../core/models/user_constraints.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../planning/domain/planning_engine.dart';
import '../../planning/presentation/plan_preview_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final Set<DateTime>? blockedDates;

  const OnboardingScreen({super.key, this.blockedDates});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 10; // +1 for start-date step

  @override
  void initState() {
    super.initState();
    if (widget.blockedDates != null && widget.blockedDates!.isNotEmpty) {
      DateTime candidate = DateTime.now();
      candidate = DateTime(candidate.year, candidate.month, candidate.day);
      while (widget.blockedDates!.any((d) => _isSameDay(d, candidate))) {
        candidate = candidate.add(const Duration(days: 1));
      }
      _startDate = candidate;
      _calendarMonth = DateTime(candidate.year, candidate.month, 1);
    }
  }

  // Local form state initialized with sensible defaults
  int _durationDays = 7;
  // 'quick' = one of the preset cards (1/3/7/14 days or months),
  // 'custom' = slider mode
  String _durationMode = 'quick'; // 'quick' | 'custom' | 'months'
  DateTime _startDate = DateTime.now(); // start date for the plan
  double _budget = 2500.0;
  int _householdSize = 2;
  String _dietaryPref = 'Vegetarian';
  final String _cuisinePref = 'Both';
  double _cuisineRatio = 0.6; // 60% Indian, 40% International
  final List<String> _appliances = ['Stovetop', 'Pressure Cooker', 'Blender'];
  String _nutritionTarget = 'Balanced';
  final Map<String, double> _pantry = {
    'salt': 500.0,
    'cooking_oil': 500.0,
    'onion': 500.0,
    'potato': 500.0,
  };

  bool _isGenerating = false;

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _generateInitialPlan();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _generateInitialPlan() async {
    setState(() => _isGenerating = true);

    final constraints = UserConstraints(
      planDurationDays: _durationDays,
      budget: _budget,
      householdSize: _householdSize,
      dietaryPreference: _dietaryPref,
      cuisinePreference: _cuisinePref,
      cuisineIndianRatio: _cuisineRatio,
      appliancesOwned: _appliances,
      nutritionTarget: _nutritionTarget,
      pantryItems: _pantry,
    );

    // Save constraints to Riverpod provider
    ref.read(userConstraintsProvider.notifier).updateConstraints(constraints);

    try {
      // Give a brief smooth progress indication
      await Future.delayed(const Duration(milliseconds: 1200));

      // Wait for BOTH recipes AND ingredients to load (needed for pricing/nutrition)
      PlanningEngine? planningEngine = ref.read(planningEngineProvider);
      if (planningEngine == null) {
        // Await both futures in parallel so engines have full data
        await Future.wait([
          ref.read(recipesProvider.future),
          ref.read(ingredientsProvider.future),
        ]);
        planningEngine = ref.read(planningEngineProvider);
      }

      MealPlan? generatedPlan;
      if (planningEngine != null) {
        // Normalise start date to midnight so no partial-day offset
        final startDate = DateTime(
          _startDate.year,
          _startDate.month,
          _startDate.day,
        );
        generatedPlan = planningEngine.generatePlan(
          constraints: constraints,
          startDate: startDate,
        );
        ref.read(allMealPlansProvider.notifier).addOrMergePlan(generatedPlan);
        ref.read(activeMealPlanProvider.notifier).setPlan(generatedPlan);
      }

      if (!mounted) return;
      if (generatedPlan != null) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 500),
            pageBuilder: (_, __, ___) => PlanPreviewScreen(plan: generatedPlan!),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 500),
            pageBuilder: (_, __, ___) => const DashboardScreen(),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    } catch (e, st) {
      debugPrint('Error generating meal plan: $e\n$st');
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate meal plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isGenerating) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/logo_with_text.png', width: 220),
              const SizedBox(height: 36),
              const SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Curating Your Perfect Meal Plan...',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Calculating nutrition, checking appliance fits & optimizing grocery budget',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _prevStep,
              )
            : (Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null),
        title: _currentStep > 0
            ? Text(
                'Step $_currentStep of ${_totalSteps - 1}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              )
            : null,
        centerTitle: true,
        actions: [
          if (_currentStep > 0 && _currentStep < _totalSteps - 1)
            TextButton(
              onPressed: _generateInitialPlan,
              child: const Text('Quick Plan', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Step progress bar
          if (_currentStep > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: LinearProgressIndicator(
                value: _currentStep / (_totalSteps - 1),
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (idx) => setState(() => _currentStep = idx),
              children: [
                _buildWelcomeStep(),
                _buildDurationStep(),
                _buildStartDateStep(), // NEW: pick which days
                _buildHouseholdStep(),
                _buildBudgetStep(),
                _buildDietStep(),
                _buildCuisineStep(),
                _buildAppliancesStep(),
                _buildNutritionTargetStep(),
                _buildPantryStep(),
              ],
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  // --- Step 0: Welcome ---
  Widget _buildWelcomeStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          Hero(
            tag: 'app_logo_with_text',
            child: Image.asset(
              'assets/logo_with_text.png',
              width: 220,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Smart Offline Meal Planning & Guided Cooking',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimaryLight,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'From your budget and pantry to delicious meals, an aggregated grocery basket, and hands-free cooking timers, 100% offline.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),
          _buildFeatureCard(
            Icons.tune,
            'Constraint Driven',
            'Budget, household size & appliance filters recalculate everything automatically.',
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            Icons.shopping_basket_outlined,
            'Unified Grocery Basket',
            'Quantities across all meals are merged, pantry stock subtracted, and rounded.',
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            Icons.timer_outlined,
            'Hands-Busy Cooking Mode',
            'Distraction-free, large-text step guide with built-in multi-timers.',
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String title, String description) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6EAE5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 1: Duration ---
  // (Step 2 = Start-Date is below the duration step)
  Widget _buildDurationStep() {
    final quickOptions = [
      {'days': 1, 'label': '1 Day', 'desc': 'Single day planning'},
      {'days': 3, 'label': '3 Days', 'desc': 'Weekend / Short sprint'},
      {'days': 7, 'label': '7 Days', 'desc': 'Most popular choice'},
      {'days': 14, 'label': '14 Days', 'desc': 'Bi-weekly meal prep'},
    ];

    final monthOptions = [
      {'months': 1, 'days': 30, 'label': '1 Month', 'desc': '~30 days'},
      {'months': 2, 'days': 60, 'label': '2 Months', 'desc': '~60 days'},
      {'months': 3, 'days': 90, 'label': '3 Months', 'desc': '~90 days'},
    ];

    return _buildStepScaffold(
      title: 'How long should this meal plan last?',
      subtitle: 'You can adjust or regenerate your plan at any time.',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick options (1-14 days)
          ...quickOptions.map((opt) {
            final isSelected =
                _durationMode == 'quick' && _durationDays == opt['days'];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => setState(() {
                  _durationDays = opt['days'] as int;
                  _durationMode = 'quick';
                }),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color:
                        isSelected ? AppTheme.primaryContainer : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          isSelected ? AppTheme.primary : AppTheme.borderLight,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: isSelected ? AppTheme.primary : Colors.grey,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              opt['label'] as String,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppTheme.primaryDark
                                    : AppTheme.textPrimaryLight,
                              ),
                            ),
                            Text(
                              opt['desc'] as String,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          // --- Month Options ---
          const SizedBox(height: 4),
          const Text(
            'Longer Plans',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Row(
            children: monthOptions.map((opt) {
              final isSelected =
                  _durationMode == 'months' &&
                  _durationDays == opt['days'] as int;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() {
                      _durationDays = opt['days'] as int;
                      _durationMode = 'months';
                    }),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryContainer
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.borderLight,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            opt['label'] as String,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppTheme.primaryDark
                                  : AppTheme.textPrimaryLight,
                            ),
                          ),
                          Text(
                            opt['desc'] as String,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          // --- Custom slider ---
          const SizedBox(height: 16),
          InkWell(
            onTap: () => setState(() {
              _durationMode = 'custom';
              // Keep current _durationDays or default to 7
              if (_durationDays > 30) _durationDays = 7;
            }),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _durationMode == 'custom'
                    ? AppTheme.primaryContainer
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _durationMode == 'custom'
                      ? AppTheme.primary
                      : AppTheme.borderLight,
                  width: _durationMode == 'custom' ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _durationMode == 'custom'
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: _durationMode == 'custom'
                            ? AppTheme.primary
                            : Colors.grey,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Custom - ${_durationMode == 'custom' ? '$_durationDays days' : 'Pick a number'}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _durationMode == 'custom'
                              ? AppTheme.primaryDark
                              : AppTheme.textPrimaryLight,
                        ),
                      ),
                    ],
                  ),
                  if (_durationMode == 'custom') ...[
                    const SizedBox(height: 12),
                    Slider(
                      value: _durationDays.toDouble().clamp(1, 30),
                      min: 1,
                      max: 30,
                      divisions: 29,
                      label: '$_durationDays days',
                      activeColor: AppTheme.primary,
                      onChanged: (val) =>
                          setState(() => _durationDays = val.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('1 day',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500)),
                        Text('30 days',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 2: Start Date ---
  Widget _buildStartDateStep() {
    final today = DateTime.now();
    // Calendar shows the month containing _startDate, or today if nothing picked
    // We use a local notifier pattern: CalendarView holds the displayed month.
    // Since this is a StatefulWidget already, we use _calendarMonth.
    final firstDayOfMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    // weekday of first day: 1=Mon ... 7=Sun; we want Sun=0 offset for the grid
    final startWeekday = (firstDayOfMonth.weekday % 7); // Sun=0 offset

    final planEnd = _startDate.add(Duration(days: _durationDays - 1));

    return _buildStepScaffold(
      title: 'When should this plan start?',
      subtitle:
          'Defaults to today. You can plan ahead for any future date — the highlighted range shows your $_durationDays-day window.',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick date chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildDateChip(
                label: 'Today',
                icon: Icons.today,
                targetDate: DateTime.now(),
              ),
              _buildDateChip(
                label: 'Tomorrow',
                icon: Icons.event,
                targetDate: DateTime.now().add(const Duration(days: 1)),
              ),
              _buildDateChip(
                label: 'Next Week',
                icon: Icons.date_range_outlined,
                targetDate: DateTime.now().add(const Duration(days: 7)),
              ),
              _buildDateChip(
                label: 'In 2 Weeks',
                icon: Icons.calendar_month_outlined,
                targetDate: DateTime.now().add(const Duration(days: 14)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tap above or select any date in the calendar below to plan ahead.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),

          // Calendar card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                // Month navigation header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() {
                        _calendarMonth = DateTime(
                            _calendarMonth.year, _calendarMonth.month - 1);
                      }),
                    ),
                    Text(
                      '${_monthName(_calendarMonth.month)} ${_calendarMonth.year}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimaryLight,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(() {
                        _calendarMonth = DateTime(
                            _calendarMonth.year, _calendarMonth.month + 1);
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Weekday header row
                Row(
                  children: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']
                      .map(
                        (d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 6),

                // Calendar grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: startWeekday + daysInMonth,
                  itemBuilder: (context, idx) {
                    if (idx < startWeekday) {
                      return const SizedBox.shrink();
                    }
                    final dayNum = idx - startWeekday + 1;
                    final cellDate = DateTime(
                      _calendarMonth.year,
                      _calendarMonth.month,
                      dayNum,
                    );
                    final isPast = cellDate.isBefore(
                        DateTime(today.year, today.month, today.day));
                    final isStart = _isSameDay(cellDate, _startDate);
                    final isEnd = _isSameDay(cellDate, planEnd);
                    final isInRange = !cellDate.isBefore(_startDate) &&
                        !cellDate.isAfter(planEnd);

                    final isBlocked = widget.blockedDates
                            ?.any((d) => _isSameDay(d, cellDate)) ??
                        false;

                    Color? bgColor;
                    Color textColor = AppTheme.textPrimaryLight;
                    if (isPast) {
                      textColor = Colors.grey.shade300;
                    } else if (isStart || isEnd) {
                      bgColor = AppTheme.primary;
                      textColor = Colors.white;
                    } else if (isInRange) {
                      bgColor = AppTheme.primaryContainer;
                      textColor = AppTheme.primaryDark;
                    } else if (isBlocked) {
                      bgColor = AppTheme.turmeric.withValues(alpha: 0.15);
                      textColor = const Color(0xFF9A6400);
                    }

                    return GestureDetector(
                      onTap: isPast ? null : () => setState(() => _startDate = cellDate),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: bgColor,
                          shape: BoxShape.circle,
                          border: isBlocked && !isStart && !isEnd && !isInRange
                              ? Border.all(color: AppTheme.turmeric.withValues(alpha: 0.5), width: 1.2)
                              : null,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: (isStart || isEnd)
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                            if (isBlocked && !isStart && !isEnd && !isInRange)
                              Positioned(
                                bottom: 2,
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.turmeric,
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
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Summary pill
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Plan: ${_formatDate(_startDate)} → ${_formatDate(planEnd)} · $_durationDays days',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryDark,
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

  // Helpers for calendar
  DateTime _calendarMonth = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;


  String _monthName(int month) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return names[month - 1];
  }

  String _formatDate(DateTime d) {
    final m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${d.day} ${m[d.month - 1]}';
  }

  /// Builds a quick-jump date chip for the start-date step.
  Widget _buildDateChip({
    required String label,
    required IconData icon,
    required DateTime targetDate,
  }) {
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final selected = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final isSelected = target == selected;

    return ActionChip(
      label: Text(label),
      avatar: Icon(icon, size: 15),
      backgroundColor: isSelected ? AppTheme.primaryContainer : Colors.white,
      side: BorderSide(
        color: isSelected ? AppTheme.primary : AppTheme.borderLight,
        width: isSelected ? 1.5 : 1,
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: isSelected ? AppTheme.primary : AppTheme.textPrimaryLight,
      ),
      iconTheme: IconThemeData(
        color: isSelected ? AppTheme.primary : Colors.grey.shade600,
      ),
      onPressed: () => setState(() {
        _startDate = target;
        _calendarMonth = target;
      }),
    );
  }

  // --- Step 3 (was 2): Household Size (now before budget) ---
  Widget _buildHouseholdStep() {
    return _buildStepScaffold(
      title: 'How many people are eating?',
      subtitle: 'Recipe quantities and nutrition scale directly to this count.',
      content: Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Column(
          children: [
            const Icon(Icons.people_outline, size: 64, color: AppTheme.primary),
            const SizedBox(height: 16),
            Text(
              '$_householdSize ${_householdSize == 1 ? 'Person' : 'People'}',
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              _householdSize == 1
                  ? 'Solo cook'
                  : _householdSize == 2
                      ? 'Couple / 2 roommates'
                      : 'Family / Group',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(
                  onPressed: _householdSize > 1
                      ? () => setState(() => _householdSize--)
                      : null,
                  icon: const Icon(Icons.remove),
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryContainer,
                    foregroundColor: AppTheme.primary,
                    minimumSize: const Size(54, 54),
                  ),
                ),
                const SizedBox(width: 36),
                IconButton.filled(
                  onPressed: _householdSize < 12
                      ? () => setState(() => _householdSize++)
                      : null,
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(54, 54),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Step 3: Budget (now after household) ---
  Widget _buildBudgetStep() {
    final presets = [1200.0, 2000.0, 2500.0, 3500.0, 5000.0];
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.castIronCard : Colors.white;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textPrimary = isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    final primaryColor = isDark ? AppTheme.primaryLight : AppTheme.primary;

    return _buildStepScaffold(
      title: 'What is your grocery budget?',
      subtitle:
          'Estimated against reference store prices. You can override prices anytime.',
      content: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Text(
                  '₹${_budget.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'for $_durationDays days · $_householdSize ${_householdSize == 1 ? 'person' : 'people'}',
                  style: TextStyle(fontSize: 14, color: textSecondary),
                ),
                const SizedBox(height: 20),
                Slider(
                  value: _budget,
                  min: 500,
                  max: 10000,
                  divisions: 38,
                  activeColor: primaryColor,
                  onChanged: (val) => setState(() => _budget = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Quick Presets',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: presets.map((p) {
              final isSelected = _budget == p;
              return ChoiceChip(
                label: Text('₹${p.toStringAsFixed(0)}'),
                selected: isSelected,
                selectedColor: isDark ? AppTheme.primaryContainerDark : AppTheme.primaryContainer,
                backgroundColor: surfaceColor,
                checkmarkColor: isDark ? AppTheme.primaryLight : AppTheme.primaryDark,
                labelStyle: TextStyle(
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? (isDark ? AppTheme.primaryLight : AppTheme.primaryDark)
                      : textPrimary,
                ),
                side: BorderSide(
                  color: isSelected ? primaryColor : borderColor,
                  width: isSelected ? 1.5 : 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: (_) => setState(() => _budget = p),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // --- Step 4: Dietary Preference ---
  Widget _buildDietStep() {
    final diets = [
      {'name': 'Vegetarian', 'desc': 'Plant foods, dairy, lentils, paneer'},
      {'name': 'Vegan',      'desc': '100% plant-based, no dairy or honey'},
      {'name': 'Eggetarian', 'desc': 'Vegetarian + eggs included'},
      {'name': 'Non-Veg',   'desc': 'Chicken, fish, mutton, eggs and veggies'},
      {'name': 'Mixed',     'desc': 'Flexible variety across all diets'},
    ];

    return _buildStepScaffold(
      title: 'What is your dietary preference?',
      subtitle: 'Recipes outside your selected diet will not be scheduled.',
      content: Column(
        children: diets.map((d) {
          final name = d['name']!;
          final isSelected = _dietaryPref == name;
          final iconColor = AppTheme.dietColor(name);
          final bgColor = AppTheme.dietBgColor(name);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => setState(() => _dietaryPref = name),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? bgColor : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? iconColor : AppTheme.borderLight,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        AppTheme.dietIcon(name),
                        color: iconColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? iconColor
                                  : AppTheme.textPrimaryLight,
                            ),
                          ),
                          Text(
                            d['desc']!,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(Icons.check_circle, color: iconColor),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // --- Step 5: Cuisine Preference ---
  Widget _buildCuisineStep() {
    return _buildStepScaffold(
      title: 'Cuisine Mix Preference',
      subtitle: 'Balance your palate between authentic Indian dishes and global favorites.',
      content: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.restaurant, size: 18, color: AppTheme.primary),
                        SizedBox(width: 6),
                        Text('Indian', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ],
                    ),
                    Text('${(_cuisineRatio * 100).toInt()}%', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.public, size: 18, color: AppTheme.accent),
                        SizedBox(width: 6),
                        Text('International', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ],
                    ),
                    Text('${((1 - _cuisineRatio) * 100).toInt()}%', style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            Slider(
              value: _cuisineRatio,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              activeColor: AppTheme.primary,
              inactiveColor: AppTheme.accentContainer,
              onChanged: (val) => setState(() => _cuisineRatio = val),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => setState(() => _cuisineRatio = 1.0),
                  child: const Text('All Indian', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: () => setState(() => _cuisineRatio = 0.5),
                  child: const Text('50 / 50 Mix', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: () => setState(() => _cuisineRatio = 0.0),
                  child: const Text('All Global', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Step 6: Appliances Owned ---
  Widget _buildAppliancesStep() {
    final applianceList = [
      {'name': 'Stovetop', 'icon': Icons.local_fire_department, 'desc': 'Standard gas or induction burner'},
      {'name': 'Pressure Cooker', 'icon': Icons.soup_kitchen, 'desc': 'Instant pot or whistle cooker'},
      {'name': 'Blender', 'icon': Icons.blender, 'desc': 'Mixer / grinder for purees & chutneys'},
      {'name': 'Oven', 'icon': Icons.microwave, 'desc': 'Baking & roasting'},
      {'name': 'Air Fryer', 'icon': Icons.wind_power, 'desc': 'Crisping with little oil'},
      {'name': 'Microwave', 'icon': Icons.door_front_door, 'desc': 'Quick heating & mug recipes'},
    ];

    return _buildStepScaffold(
      title: 'Which appliances do you have?',
      subtitle: 'Recipes requiring appliances you do not own will be hidden.',
      content: Column(
        children: applianceList.map((app) {
          final isOwned = _appliances.contains(app['name']);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CheckboxListTile(
              value: isOwned,
              activeColor: AppTheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isOwned ? AppTheme.primary : AppTheme.borderLight,
                ),
              ),
              tileColor: isOwned ? AppTheme.primaryContainer.withValues(alpha: 0.5) : Colors.white,
              secondary: Icon(app['icon'] as IconData, color: isOwned ? AppTheme.primary : Colors.grey),
              title: Text(
                app['name'] as String,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                app['desc'] as String,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              onChanged: (checked) {
                setState(() {
                  if (checked == true) {
                    _appliances.add(app['name'] as String);
                  } else {
                    _appliances.remove(app['name'] as String);
                  }
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // --- Step 7: Nutrition Target ---
  Widget _buildNutritionTargetStep() {
    final targets = [
      {'name': 'Balanced', 'desc': 'Standard macro distribution (~50% carbs, 20% prot, 30% fat)'},
      {'name': 'High Protein', 'desc': 'Emphasizes lentils, paneer, eggs, chicken, and tofu'},
      {'name': 'Low Carb', 'desc': 'Minimizes grains and focuses on vegetables & proteins'},
      {'name': 'Calorie Deficit', 'desc': 'Nutrient-dense meals optimized for weight management'},
    ];

    return _buildStepScaffold(
      title: 'Select a Nutrition Target',
      subtitle: 'Helps the planning engine pick and balance meals.',
      content: Column(
        children: targets.map((t) {
          final isSelected = _nutritionTarget == t['name'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => setState(() => _nutritionTarget = t['name']!),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primaryContainer : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? AppTheme.primary : AppTheme.borderLight,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.check_circle : Icons.radio_button_off,
                      color: isSelected ? AppTheme.primary : Colors.grey,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t['name']!,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppTheme.primaryDark
                                  : AppTheme.textPrimaryLight,
                            ),
                          ),
                          Text(
                            t['desc']!,
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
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
    );
  }

  // --- Step 8: Pantry Items ---
  Widget _buildPantryStep() {
    final commonPantry = [
      {'id': 'cooking_oil', 'name': 'Cooking Oil', 'qty': 500.0},
      {'id': 'salt', 'name': 'Salt', 'qty': 500.0},
      {'id': 'onion', 'name': 'Onions', 'qty': 500.0},
      {'id': 'potato', 'name': 'Potatoes', 'qty': 500.0},
      {'id': 'garlic', 'name': 'Garlic', 'qty': 100.0},
      {'id': 'ginger', 'name': 'Ginger', 'qty': 100.0},
      {'id': 'turmeric', 'name': 'Turmeric (Haldi)', 'qty': 100.0},
      {'id': 'cumin_seeds', 'name': 'Cumin Seeds (Jeera)', 'qty': 100.0},
      {'id': 'basmati_rice', 'name': 'Basmati Rice', 'qty': 1000.0},
      {'id': 'atta', 'name': 'Wheat Flour (Atta)', 'qty': 1000.0},
    ];

    return _buildStepScaffold(
      title: 'Do you already have these in your pantry?',
      subtitle:
          'Selected items will be automatically subtracted from your grocery shopping list.',
      content: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: commonPantry.map((item) {
          final id = item['id'] as String;
          final isOwned = _pantry.containsKey(id);
          return FilterChip(
            label: Text(item['name'] as String),
            selected: isOwned,
            selectedColor: AppTheme.primaryContainer,
            checkmarkColor: AppTheme.primary,
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _pantry[id] = item['qty'] as double;
                } else {
                  _pantry.remove(id);
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStepScaffold({
    required String title,
    required String subtitle,
    required Widget content,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.displayFont(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: AppTheme.bodyFont(
              fontSize: 14,
              color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 24),
          content,
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = theme.scaffoldBackgroundColor;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final isLastStep = _currentStep == _totalSteps - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(top: BorderSide(color: borderColor, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_currentStep > 0) ...[
              OutlinedButton(
                onPressed: _prevStep,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                  side: BorderSide(color: borderColor, width: 1.5),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  minimumSize: const Size(50, 52),
                ),
                child: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  onPressed: _nextStep,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _currentStep == 0
                            ? 'Get Started'
                            : isLastStep
                                ? 'Generate My Meal Plan'
                                : 'Continue',
                        style: AppTheme.bodyFont(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isLastStep
                            ? Icons.auto_awesome_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
