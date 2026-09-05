import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tadka/core/models/meal_plan.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/core/providers/app_providers.dart';
import 'package:tadka/features/planning/presentation/day_detail_sheet.dart';
import 'package:tadka/features/planning/presentation/my_plans_screen.dart';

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

  final testPlan1 = MealPlan(
    id: 'plan_1',
    startDate: DateTime(2026, 9, 7),
    durationDays: 3,
    budget: 1500,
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
      PlannedMeal(
        id: 'm2',
        dayIndex: 1,
        mealType: 'Lunch',
        recipe: sampleRecipe,
        servings: 2,
        estimatedCost: 120,
      ),
    ],
  );

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('AllMealPlansNotifier & MyPlansScreen Tests', () {
    test('AllMealPlansNotifier add, delete day, and delete plan', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(allMealPlansProvider.notifier);
      await pumpEventQueue();
      expect(container.read(allMealPlansProvider), isEmpty);

      // Add plan
      notifier.addOrMergePlan(testPlan1);
      expect(container.read(allMealPlansProvider).length, 1);

      // Delete day 0
      notifier.deleteDay('plan_1', 0);
      final updated = container.read(allMealPlansProvider).first;
      expect(updated.meals.any((m) => m.dayIndex == 0), isFalse);
      expect(updated.meals.any((m) => m.dayIndex == 1), isTrue);

      // Delete entire plan
      notifier.deletePlan('plan_1');
      expect(container.read(allMealPlansProvider), isEmpty);
    });

    testWidgets('MyPlansScreen displays empty state when no plans exist',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MyPlansScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Meal Plans Yet'), findsOneWidget);
      expect(find.text('Create First Plan'), findsOneWidget);
    });

    testWidgets('MyPlansScreen displays plans and day rows',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(allMealPlansProvider.notifier).addOrMergePlan(testPlan1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: MyPlansScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Plans'), findsOneWidget);
      expect(find.textContaining('7 Sep'), findsWidgets);
      expect(find.textContaining('3 days · 2 meals'), findsOneWidget);
      expect(find.text('Quick Maharashtrian Kanda Poha'), findsWidgets);
    });

    testWidgets('DayDetailSheet displays meals and handles delete',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(allMealPlansProvider.notifier).addOrMergePlan(testPlan1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    DayDetailSheet.show(
                      context,
                      date: DateTime(2026, 9, 7),
                      plan: testPlan1,
                      meals: testPlan1.mealsForDay(0),
                    );
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open the sheet
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Verify sheet is open and shows meals
      expect(find.text('Delete Day'), findsOneWidget);
      expect(find.text('Delete Plan'), findsOneWidget);
      expect(find.text('Quick Maharashtrian Kanda Poha'), findsOneWidget);

      // Tap Delete Day
      await tester.tap(find.text('Delete Day'));
      await tester.pumpAndSettle();

      // Verify confirmation dialog appears
      expect(find.text('Delete this day?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Verify day was removed from provider
      final planAfter = container.read(allMealPlansProvider).first;
      expect(planAfter.meals.any((m) => m.dayIndex == 0), isFalse);
    });
  });
}
