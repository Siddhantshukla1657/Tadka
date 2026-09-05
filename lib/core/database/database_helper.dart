import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/ingredient.dart';
import '../models/recipe.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  Database? _database;
  bool _useFallback = false;
  List<Ingredient>? _cachedIngredients;
  List<Recipe>? _cachedRecipes;

  Future<Database?> get database async {
    if (_useFallback) return null;
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database;
  }

  Future<Database?> _initDatabase() async {
    if (kIsWeb) {
      _useFallback = true;
      return null;
    }

    try {
      if (Platform.isWindows || Platform.isLinux) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      }

      final docsDir = await getApplicationDocumentsDirectory();
      final dbPath = p.join(docsDir.path, 'tadka_app.db');

      final db = await openDatabase(
        dbPath,
        version: 3,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );

      await _ensureSeedUpToDate(db);

      return db;
    } catch (e) {
      debugPrint('SQLite initialization error ($e). Activating fallback storage mode.');
      _useFallback = true;
      return null;
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      // Migrate from v2 (single stored_meal_plan) to v3 (multi meal_plans + planned_meals)
      await db.execute('DROP TABLE IF EXISTS stored_meal_plan');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS meal_plans (
          id TEXT PRIMARY KEY,
          start_date TEXT NOT NULL,
          duration_days INTEGER NOT NULL,
          budget REAL NOT NULL,
          household_size INTEGER NOT NULL,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS planned_meals (
          id TEXT PRIMARY KEY,
          plan_id TEXT NOT NULL,
          day_index INTEGER NOT NULL,
          meal_type TEXT NOT NULL,
          recipe_id TEXT NOT NULL,
          servings INTEGER NOT NULL,
          custom_qty_json TEXT NOT NULL,
          estimated_cost REAL NOT NULL,
          FOREIGN KEY (plan_id) REFERENCES meal_plans(id) ON DELETE CASCADE
        )
      ''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_pm_plan ON planned_meals(plan_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_pm_day ON planned_meals(plan_id, day_index)');
    }
  }

  Future<void> _ensureSeedUpToDate(Database db) async {
    const int bundledVersion = 6;

    final rows = await db.query('seed_meta', where: 'key = ?', whereArgs: ['seed_version']);
    final int currentVersion = rows.isNotEmpty
        ? (rows.first['value'] as int? ?? 0)
        : 0;

    if (currentVersion < bundledVersion) {
      debugPrint('Seed version mismatch ($currentVersion < $bundledVersion). Re-seeding...');
      await db.delete('recipes');
      await db.delete('ingredients');
      await _seedDatabase(db);
      await db.insert(
        'seed_meta',
        {'key': 'seed_version', 'value': bundledVersion},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Ingredients Table
    await db.execute('''
      CREATE TABLE ingredients (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        unit TEXT NOT NULL,
        reference_price REAL NOT NULL,
        calories_per_100g REAL NOT NULL,
        protein_per_100g REAL NOT NULL,
        carbs_per_100g REAL NOT NULL,
        fat_per_100g REAL NOT NULL,
        fiber_per_100g REAL NOT NULL
      )
    ''');

    // Recipes Table
    await db.execute('''
      CREATE TABLE recipes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        cuisine TEXT NOT NULL,
        region TEXT,
        meal_type TEXT NOT NULL,
        diet_type TEXT NOT NULL,
        base_servings INTEGER NOT NULL,
        prep_min INTEGER NOT NULL,
        cook_min INTEGER NOT NULL,
        appliances TEXT NOT NULL,
        ingredients TEXT NOT NULL,
        steps TEXT NOT NULL
      )
    ''');

    // User Price Overrides
    await db.execute('''
      CREATE TABLE user_price_overrides (
        ingredient_id TEXT PRIMARY KEY,
        user_price REAL NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // User Pantry Stock
    await db.execute('''
      CREATE TABLE user_pantry (
        ingredient_id TEXT PRIMARY KEY,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL
      )
    ''');

    // Multi Meal Plans table (replaces stored_meal_plan)
    await db.execute('''
      CREATE TABLE meal_plans (
        id TEXT PRIMARY KEY,
        start_date TEXT NOT NULL,
        duration_days INTEGER NOT NULL,
        budget REAL NOT NULL,
        household_size INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Planned Meals (one row per meal slot, linked to a plan)
    await db.execute('''
      CREATE TABLE planned_meals (
        id TEXT PRIMARY KEY,
        plan_id TEXT NOT NULL,
        day_index INTEGER NOT NULL,
        meal_type TEXT NOT NULL,
        recipe_id TEXT NOT NULL,
        servings INTEGER NOT NULL,
        custom_qty_json TEXT NOT NULL,
        estimated_cost REAL NOT NULL,
        FOREIGN KEY (plan_id) REFERENCES meal_plans(id) ON DELETE CASCADE
      )
    ''');

    // Seed metadata table
    await db.execute('''
      CREATE TABLE seed_meta (
        key TEXT PRIMARY KEY,
        value INTEGER NOT NULL
      )
    ''');

    // Indexes
    await db.execute('CREATE INDEX idx_recipe_cuisine ON recipes(cuisine)');
    await db.execute('CREATE INDEX idx_recipe_diet ON recipes(diet_type)');
    await db.execute('CREATE INDEX idx_recipe_meal ON recipes(meal_type)');
    await db.execute('CREATE INDEX idx_pm_plan ON planned_meals(plan_id)');
    await db.execute('CREATE INDEX idx_pm_day ON planned_meals(plan_id, day_index)');
  }

  Future<void> _seedDatabase(Database db) async {
    try {
      final jsonStr =
          await rootBundle.loadString('assets/data/tadka_seed_data.json');
      final Map<String, dynamic> data = jsonDecode(jsonStr);

      final batch = db.batch();

      final ingredients = data['ingredients'] as List<dynamic>;
      for (final item in ingredients) {
        final ing = Ingredient.fromJson(item as Map<String, dynamic>);
        batch.insert('ingredients', ing.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final recipes = data['recipes'] as List<dynamic>;
      for (final item in recipes) {
        final rec = Recipe.fromJson(item as Map<String, dynamic>);
        batch.insert('recipes', rec.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await batch.commit(noResult: true);
      debugPrint('Database seeded successfully with ${ingredients.length} ingredients and ${recipes.length} recipes.');
    } catch (e) {
      debugPrint('Error seeding database: $e');
    }
  }

  // --- DAO Methods ---

  Future<void> _loadBundledJsonIfFallback() async {
    if (_cachedIngredients != null && _cachedRecipes != null) return;
    try {
      final jsonStr =
          await rootBundle.loadString('assets/data/tadka_seed_data.json');
      final Map<String, dynamic> data = jsonDecode(jsonStr);

      _cachedIngredients = (data['ingredients'] as List<dynamic>)
          .map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
          .toList();

      _cachedRecipes = (data['recipes'] as List<dynamic>)
          .map((e) => Recipe.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error loading bundled json fallback: $e');
      _cachedIngredients ??= [];
      _cachedRecipes ??= [];
    }
  }

  Future<List<Ingredient>> getAllIngredients() async {
    final db = await database;
    if (db == null || _useFallback) {
      await _loadBundledJsonIfFallback();
      return _cachedIngredients ?? [];
    }
    final List<Map<String, dynamic>> maps = await db.query('ingredients');
    return maps.map((m) => Ingredient.fromMap(m)).toList();
  }

  Future<Ingredient?> getIngredientById(String id) async {
    final db = await database;
    if (db == null || _useFallback) {
      await _loadBundledJsonIfFallback();
      final list = _cachedIngredients ?? [];
      for (final ing in list) {
        if (ing.id == id) return ing;
      }
      return null;
    }
    final maps = await db.query(
      'ingredients',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Ingredient.fromMap(maps.first);
  }

  Future<List<Recipe>> getAllRecipes() async {
    final db = await database;
    if (db == null || _useFallback) {
      await _loadBundledJsonIfFallback();
      return _cachedRecipes ?? [];
    }
    final List<Map<String, dynamic>> maps = await db.query('recipes');
    return maps.map((m) => Recipe.fromMap(m)).toList();
  }

  Future<Map<String, double>> getUserPriceOverrides() async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString('user_price_overrides');
      if (str == null) return {};
      final map = jsonDecode(str) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }
    final maps = await db.query('user_price_overrides');
    final result = <String, double>{};
    for (final row in maps) {
      result[row['ingredient_id'] as String] =
          (row['user_price'] as num).toDouble();
    }
    return result;
  }

  Future<void> setUserPriceOverride(String ingredientId, double price) async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      final current = await getUserPriceOverrides();
      current[ingredientId] = price;
      await prefs.setString('user_price_overrides', jsonEncode(current));
      return;
    }
    await db.insert(
      'user_price_overrides',
      {
        'ingredient_id': ingredientId,
        'user_price': price,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, double>> getUserPantry() async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString('user_pantry');
      if (str == null) return {};
      final map = jsonDecode(str) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }
    final maps = await db.query('user_pantry');
    final result = <String, double>{};
    for (final row in maps) {
      result[row['ingredient_id'] as String] =
          (row['quantity'] as num).toDouble();
    }
    return result;
  }

  Future<void> saveUserPantry(Map<String, double> pantry) async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_pantry', jsonEncode(pantry));
      return;
    }
    final batch = db.batch();
    batch.delete('user_pantry');
    pantry.forEach((ingId, qty) {
      batch.insert('user_pantry', {
        'ingredient_id': ingId,
        'quantity': qty,
        'unit': 'g',
      });
    });
    await batch.commit(noResult: true);
  }

  // ─── Multi-Plan CRUD ─────────────────────────────────────────────────────

  /// Saves (upsert) a list of MealPlan objects. Each plan's meals replace
  /// any existing meals for that plan_id.
  Future<void> saveMealPlans(List<Map<String, dynamic>> plansJson) async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('all_meal_plans_v3', jsonEncode(plansJson));
      return;
    }

    // Use a transaction for atomicity
    await db.transaction((txn) async {
      // Delete all existing plan data and rewrite (simplest consistency strategy)
      await txn.delete('planned_meals');
      await txn.delete('meal_plans');

      for (final plan in plansJson) {
        final now = DateTime.now().toIso8601String();
        await txn.insert(
          'meal_plans',
          {
            'id': plan['id'] as String,
            'start_date': plan['start_date'] as String,
            'duration_days': plan['duration_days'] as int,
            'budget': (plan['budget'] as num).toDouble(),
            'household_size': plan['household_size'] as int,
            'created_at': (plan['created_at'] as String?) ?? now,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        final meals = plan['meals'] as List<dynamic>;
        for (final m in meals) {
          await txn.insert(
            'planned_meals',
            {
              'id': m['id'] as String,
              'plan_id': plan['id'] as String,
              'day_index': m['day_index'] as int,
              'meal_type': m['meal_type'] as String,
              'recipe_id': m['recipe_id'] as String,
              'servings': m['servings'] as int,
              'custom_qty_json': jsonEncode(m['custom_qty'] ?? {}),
              'estimated_cost': (m['estimated_cost'] as num? ?? 0.0).toDouble(),
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  /// Loads all MealPlans as raw JSON maps.
  Future<List<Map<String, dynamic>>> loadAllMealPlans() async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      // Migrate legacy single-plan data if present
      final legacy = prefs.getString('stored_meal_plan');
      final multi = prefs.getString('all_meal_plans_v3');
      if (multi != null) {
        return List<Map<String, dynamic>>.from(
          (jsonDecode(multi) as List<dynamic>)
              .map((e) => Map<String, dynamic>.from(e as Map)),
        );
      }
      if (legacy != null && legacy.isNotEmpty) {
        // Migrate single plan
        try {
          final decoded = jsonDecode(legacy) as Map<String, dynamic>;
          return [decoded];
        } catch (_) {}
      }
      return [];
    }

    final planRows = await db.query('meal_plans', orderBy: 'start_date ASC');
    final result = <Map<String, dynamic>>[];

    for (final planRow in planRows) {
      final planId = planRow['id'] as String;
      final mealRows = await db.query(
        'planned_meals',
        where: 'plan_id = ?',
        whereArgs: [planId],
      );

      result.add({
        'id': planId,
        'start_date': planRow['start_date'],
        'duration_days': planRow['duration_days'],
        'budget': planRow['budget'],
        'household_size': planRow['household_size'],
        'created_at': planRow['created_at'],
        'meals': mealRows.map((m) => {
              'id': m['id'],
              'day_index': m['day_index'],
              'meal_type': m['meal_type'],
              'recipe_id': m['recipe_id'],
              'servings': m['servings'],
              'custom_qty': jsonDecode(m['custom_qty_json'] as String? ?? '{}'),
              'estimated_cost': m['estimated_cost'],
            }).toList(),
      });
    }

    return result;
  }

  // Legacy compatibility — kept so existing callers don't break during migration
  Future<void> saveActiveMealPlan(String planJson) async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('stored_meal_plan', planJson);
      return;
    }
    // No-op: new code uses saveMealPlans
  }

  Future<String?> getActiveMealPlan() async {
    final db = await database;
    if (db == null || _useFallback) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('stored_meal_plan');
    }
    // Legacy: not used by new code but kept for safety
    return null;
  }
}
