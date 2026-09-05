import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadka/core/models/meal_plan.dart';
import 'package:tadka/core/models/recipe.dart';
import 'package:tadka/features/planning/presentation/plan_preview_screen.dart';

void main() {
  testWidgets('PlanPreviewScreen renders week overview and daily meal previews',
      (WidgetTester tester) async {
    const sampleRecipe1 = Recipe(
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

    const sampleRecipe2 = Recipe(
      id: 'dal_tadka',
      title: 'Homestyle Dal Tadka',
      description: 'Lentils',
      cuisine: 'Indian',
      region: 'North',
      mealType: 'Lunch',
      dietType: 'Vegetarian',
      baseServings: 2,
      prepMin: 10,
      cookMin: 20,
      appliances: ['Stovetop'],
      ingredients: [],
      steps: [],
    );

    final plan = MealPlan(
      id: 'test_plan',
      startDate: DateTime(2026, 9, 7), // A Monday
      durationDays: 2,
      budget: 2000,
      householdSize: 2,
      meals: const [
        PlannedMeal(
          id: 'm1',
          dayIndex: 0,
          mealType: 'Breakfast',
          recipe: sampleRecipe1,
          servings: 2,
        ),
        PlannedMeal(
          id: 'm2',
          dayIndex: 0,
          mealType: 'Lunch',
          recipe: sampleRecipe2,
          servings: 2,
        ),
      ],
    );

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: PlanPreviewScreen(plan: plan),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title and day 1 heading
    expect(find.text('Menu Preview'), findsOneWidget);
    expect(find.text('Scheduled Days'), findsOneWidget);
    expect(find.text('Day 1'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);

    // Verify meal slot rows (rendered in both calendar preview chip and meal card)
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Quick Maharashtrian Kanda Poha'), findsAtLeastNWidgets(1));
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Homestyle Dal Tadka'), findsAtLeastNWidgets(1));

    // Verify primary action button
    expect(find.text('Confirm Plan →'), findsOneWidget);
  });
}
