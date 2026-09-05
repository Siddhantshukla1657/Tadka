import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tadka/core/models/meal_plan.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/core/providers/app_providers.dart';
import 'package:tadka/features/planning/presentation/plan_preview_screen.dart';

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

  final plan1 = MealPlan(
    id: 'plan_1',
    startDate: todayMidnight,
    durationDays: 5,
    budget: 2000,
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

  final plan2 = MealPlan(
    id: 'plan_2',
    startDate: todayMidnight.add(const Duration(days: 7)),
    durationDays: 5,
    budget: 2000,
    householdSize: 2,
    meals: const [
      PlannedMeal(
        id: 'm2',
        dayIndex: 0,
        mealType: 'Breakfast',
        recipe: sampleRecipe,
        servings: 2,
        estimatedCost: 95,
      ),
    ],
  );

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('PlanPreviewScreen Calendar View Tests', () {
    testWidgets(
        'Renders calendar view mode and reactively updates when another plan is added',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Add plan 1
      container.read(allMealPlansProvider.notifier).addOrMergePlan(plan1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: PlanPreviewScreen(
              plan: plan1,
              isFromDashboard: true,
              initialCalendarView: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Calendar View is active
      expect(find.text('Plan Calendar'), findsOneWidget);
      expect(find.text('Calendar View'), findsOneWidget);
      expect(find.text('Menu List'), findsOneWidget);
      expect(find.textContaining('1 meal plan'), findsOneWidget);

      // Now dynamically add plan 2 (simulate updating / creating another plan)
      container.read(allMealPlansProvider.notifier).addOrMergePlan(plan2);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify calendar reactively updated to reflect 2 plans
      expect(find.textContaining('2 meal plans'), findsOneWidget);

      // Tap to switch to Menu List view
      await tester.tap(find.text('Menu List'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Menu List view is displayed
      expect(find.text('Scheduled Days'), findsOneWidget);

      // Tap back to Calendar View
      await tester.tap(find.text('Calendar View'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('2 meal plans'), findsOneWidget);
    });
  });
}
