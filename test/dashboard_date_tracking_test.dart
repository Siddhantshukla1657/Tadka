import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tadka/core/models/meal_plan.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/core/providers/app_providers.dart';
import 'package:tadka/features/dashboard/presentation/dashboard_screen.dart';

void main() {
  const sampleRecipe = Recipe(
    id: 'kanda_poha',
    title: 'Quick Maharashtrian Kanda Poha',
    description: 'Fluffy poha',
    cuisine: 'Indian',
    region: 'West',
    mealType: 'Breakfast',
    dietType: 'Vegetarian',
    baseServings: 2,
    prepMin: 10,
    cookMin: 15,
    appliances: ['Stovetop'],
    ingredients: [],
    steps: [],
  );

  final now = DateTime.now();
  final todayMidnight = DateTime(now.year, now.month, now.day);

  // Plan 1: Today to +6 days (e.g., 5-11 Sep)
  final plan1 = MealPlan(
    id: 'plan_today',
    startDate: todayMidnight,
    durationDays: 7,
    budget: 2500,
    householdSize: 2,
    meals: const [
      PlannedMeal(
        id: 'm1',
        dayIndex: 0,
        mealType: 'Breakfast',
        recipe: sampleRecipe,
        servings: 2,
        estimatedCost: 80,
      ),
    ],
  );

  // Plan 2: Starts 7 days in future (e.g., 12-18 Sep)
  final plan2 = MealPlan(
    id: 'plan_future',
    startDate: todayMidnight.add(const Duration(days: 7)),
    durationDays: 7,
    budget: 2500,
    householdSize: 2,
    meals: const [
      PlannedMeal(
        id: 'm2',
        dayIndex: 0,
        mealType: 'Breakfast',
        recipe: sampleRecipe,
        servings: 2,
        estimatedCost: 90,
      ),
    ],
  );

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Dashboard Multi-Plan Date Tracking Tests', () {
    testWidgets(
        'Dashboard automatically displays plan covering today and labels true today as Today',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Add both plans
      container.read(allMealPlansProvider.notifier).addOrMergePlan(plan1);
      container.read(allMealPlansProvider.notifier).addOrMergePlan(plan2);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: DashboardScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Verify Plan 1 (covering today) is shown
      expect(find.text('WHAT TO MAKE TODAY'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);

      // Verify Plan Switcher exists showing both plans
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('UPCOMING'), findsOneWidget);

      // Switch to the future plan (Plan 2)
      await tester.tap(find.text('UPCOMING'));
      await tester.pump(const Duration(milliseconds: 500));

      // In Plan 2 (starting +7 days from now):
      // It must NOT say "WHAT TO MAKE TODAY" or label Day 1 as "Today"
      expect(find.text('WHAT TO MAKE TODAY'), findsNothing);
      expect(find.text('DAY 1 MEALS'), findsOneWidget);
      expect(find.text('Day 1'), findsOneWidget);

      // Verify "Go to Today's Plan" button is shown
      expect(find.text("Go to Today's Plan"), findsOneWidget);

      // Tap "Go to Today's Plan" to return to Plan 1
      await tester.tap(find.text("Go to Today's Plan"));
      await tester.pump(const Duration(milliseconds: 500));

      // Verify we are back on today's plan
      expect(find.text('WHAT TO MAKE TODAY'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
    });
  });
}
