import os
import json
import csv
import re

DATA_RAW = os.path.join('data', 'raw')
OUTPUT_SEED = os.path.join('assets', 'data', 'tadka_seed_data.json')

# 1. Base Canonical Ingredients & Reference Prices (INR)
# We start with our curated canonical ingredients, and expand as needed.
canonical_ingredients = {
    # Vegetables
    "onion": {"name": "Onion", "category": "Vegetables", "unit": "g", "price": 0.04, "cal": 40, "prot": 1.1, "carb": 9.3, "fat": 0.1, "fib": 1.7},
    "tomato": {"name": "Tomato", "category": "Vegetables", "unit": "g", "price": 0.04, "cal": 18, "prot": 0.9, "carb": 3.9, "fat": 0.2, "fib": 1.2},
    "potato": {"name": "Potato", "category": "Vegetables", "unit": "g", "price": 0.03, "cal": 77, "prot": 2.0, "carb": 17.5, "fat": 0.1, "fib": 2.2},
    "ginger": {"name": "Ginger", "category": "Vegetables", "unit": "g", "price": 0.12, "cal": 80, "prot": 1.8, "carb": 17.8, "fat": 0.7, "fib": 2.0},
    "garlic": {"name": "Garlic", "category": "Vegetables", "unit": "g", "price": 0.15, "cal": 149, "prot": 6.4, "carb": 33.1, "fat": 0.5, "fib": 2.1},
    "green_chili": {"name": "Green Chili", "category": "Vegetables", "unit": "g", "price": 0.08, "cal": 40, "prot": 1.9, "carb": 8.8, "fat": 0.2, "fib": 1.5},
    "coriander_leaves": {"name": "Fresh Coriander", "category": "Vegetables", "unit": "g", "price": 0.06, "cal": 23, "prot": 2.1, "carb": 3.7, "fat": 0.5, "fib": 2.8},
    "spinach": {"name": "Spinach (Palak)", "category": "Vegetables", "unit": "g", "price": 0.05, "cal": 23, "prot": 2.9, "carb": 3.6, "fat": 0.4, "fib": 2.2},
    "cauliflower": {"name": "Cauliflower (Gobi)", "category": "Vegetables", "unit": "g", "price": 0.05, "cal": 25, "prot": 1.9, "carb": 5.0, "fat": 0.3, "fib": 2.0},
    "bell_pepper": {"name": "Bell Pepper (Capsicum)", "category": "Vegetables", "unit": "g", "price": 0.08, "cal": 31, "prot": 1.0, "carb": 6.0, "fat": 0.3, "fib": 2.1},
    "carrot": {"name": "Carrot", "category": "Vegetables", "unit": "g", "price": 0.05, "cal": 41, "prot": 0.9, "carb": 9.6, "fat": 0.2, "fib": 2.8},
    "green_peas": {"name": "Green Peas (Matar)", "category": "Vegetables", "unit": "g", "price": 0.08, "cal": 81, "prot": 5.4, "carb": 14.5, "fat": 0.4, "fib": 5.7},
    "cucumber": {"name": "Cucumber", "category": "Vegetables", "unit": "g", "price": 0.04, "cal": 15, "prot": 0.7, "carb": 3.6, "fat": 0.1, "fib": 0.5},
    "lemon": {"name": "Lemon", "category": "Vegetables", "unit": "pc", "price": 5.0, "cal": 20, "prot": 0.5, "carb": 5.0, "fat": 0.1, "fib": 1.0},
    "mushroom": {"name": "Mushroom", "category": "Vegetables", "unit": "g", "price": 0.15, "cal": 22, "prot": 3.1, "carb": 3.3, "fat": 0.3, "fib": 1.0},
    "avocado": {"name": "Avocado", "category": "Vegetables", "unit": "g", "price": 0.25, "cal": 160, "prot": 2.0, "carb": 8.5, "fat": 14.7, "fib": 6.7},
    "curry_leaves": {"name": "Curry Leaves", "category": "Vegetables", "unit": "g", "price": 0.10, "cal": 108, "prot": 6.1, "carb": 18.7, "fat": 1.0, "fib": 6.4},

    # Dairy
    "paneer": {"name": "Paneer", "category": "Dairy", "unit": "g", "price": 0.45, "cal": 296, "prot": 18.3, "carb": 4.5, "fat": 22.0, "fib": 0.0},
    "tofu": {"name": "Tofu", "category": "Dairy", "unit": "g", "price": 0.30, "cal": 76, "prot": 8.0, "carb": 1.9, "fat": 4.8, "fib": 0.3},
    "curd": {"name": "Yogurt / Curd", "category": "Dairy", "unit": "g", "price": 0.07, "cal": 61, "prot": 3.5, "carb": 4.7, "fat": 3.3, "fib": 0.0},
    "milk": {"name": "Milk", "category": "Dairy", "unit": "ml", "price": 0.06, "cal": 60, "prot": 3.2, "carb": 4.8, "fat": 3.2, "fib": 0.0},
    "butter": {"name": "Butter", "category": "Dairy", "unit": "g", "price": 0.60, "cal": 717, "prot": 0.9, "carb": 0.1, "fat": 81.1, "fib": 0.0},
    "ghee": {"name": "Desi Ghee", "category": "Dairy", "unit": "g", "price": 0.70, "cal": 900, "prot": 0.0, "carb": 0.0, "fat": 99.5, "fib": 0.0},
    "cheese_cheddar": {"name": "Cheese", "category": "Dairy", "unit": "g", "price": 0.55, "cal": 403, "prot": 24.9, "carb": 1.3, "fat": 33.1, "fib": 0.0},
    "fresh_cream": {"name": "Fresh Cream", "category": "Dairy", "unit": "g", "price": 0.35, "cal": 340, "prot": 2.5, "carb": 3.0, "fat": 36.0, "fib": 0.0},

    # Meat & Eggs
    "chicken_breast": {"name": "Chicken Breast", "category": "Meat", "unit": "g", "price": 0.28, "cal": 165, "prot": 31.0, "carb": 0.0, "fat": 3.6, "fib": 0.0},
    "egg": {"name": "Egg", "category": "Meat", "unit": "pc", "price": 7.0, "cal": 74, "prot": 6.3, "carb": 0.4, "fat": 5.0, "fib": 0.0},
    "fish_fillet": {"name": "Fish Fillet", "category": "Meat", "unit": "g", "price": 0.40, "cal": 105, "prot": 22.0, "carb": 0.0, "fat": 1.2, "fib": 0.0},
    "mutton": {"name": "Mutton", "category": "Meat", "unit": "g", "price": 0.75, "cal": 250, "prot": 25.0, "carb": 0.0, "fat": 16.0, "fib": 0.0},
    "beef": {"name": "Beef / Minced Meat", "category": "Meat", "unit": "g", "price": 0.45, "cal": 250, "prot": 26.0, "carb": 0.0, "fat": 15.0, "fib": 0.0},

    # Grains & Pulses
    "basmati_rice": {"name": "Basmati Rice", "category": "Grains", "unit": "g", "price": 0.10, "cal": 360, "prot": 7.0, "carb": 78.0, "fat": 0.6, "fib": 1.3},
    "atta": {"name": "Wheat Flour (Atta)", "category": "Grains", "unit": "g", "price": 0.05, "cal": 340, "prot": 12.0, "carb": 72.0, "fat": 1.7, "fib": 10.7},
    "pasta": {"name": "Pasta", "category": "Grains", "unit": "g", "price": 0.15, "cal": 371, "prot": 13.0, "carb": 74.0, "fat": 1.5, "fib": 3.2},
    "oats": {"name": "Rolled Oats", "category": "Grains", "unit": "g", "price": 0.18, "cal": 389, "prot": 16.9, "carb": 66.3, "fat": 6.9, "fib": 10.6},
    "poha": {"name": "Flattened Rice (Poha)", "category": "Grains", "unit": "g", "price": 0.06, "cal": 350, "prot": 6.6, "carb": 77.0, "fat": 1.0, "fib": 2.0},
    "toor_dal": {"name": "Toor Dal", "category": "Grains", "unit": "g", "price": 0.16, "cal": 343, "prot": 22.0, "carb": 63.0, "fat": 1.5, "fib": 15.0},
    "moong_dal": {"name": "Moong Dal", "category": "Grains", "unit": "g", "price": 0.14, "cal": 347, "prot": 24.0, "carb": 60.0, "fat": 1.2, "fib": 16.3},
    "chana_dal": {"name": "Chana Dal", "category": "Grains", "unit": "g", "price": 0.12, "cal": 364, "prot": 20.0, "carb": 60.0, "fat": 5.6, "fib": 17.0},
    "chickpeas": {"name": "Chickpeas (Chana)", "category": "Grains", "unit": "g", "price": 0.15, "cal": 364, "prot": 19.0, "carb": 61.0, "fat": 6.0, "fib": 17.4},
    "rajma": {"name": "Kidney Beans (Rajma)", "category": "Grains", "unit": "g", "price": 0.16, "cal": 333, "prot": 24.0, "carb": 60.0, "fat": 0.8, "fib": 25.0},
    "bread": {"name": "Bread", "category": "Grains", "unit": "pc", "price": 3.0, "cal": 75, "prot": 3.5, "carb": 13.0, "fat": 1.0, "fib": 1.9},

    # Pantry & Spices
    "cooking_oil": {"name": "Cooking Oil", "category": "Pantry", "unit": "ml", "price": 0.16, "cal": 884, "prot": 0.0, "carb": 0.0, "fat": 100.0, "fib": 0.0},
    "cumin_seeds": {"name": "Cumin Seeds (Jeera)", "category": "Pantry", "unit": "g", "price": 0.35, "cal": 375, "prot": 17.8, "carb": 44.2, "fat": 22.3, "fib": 10.5},
    "mustard_seeds": {"name": "Mustard Seeds (Rai)", "category": "Pantry", "unit": "g", "price": 0.20, "cal": 508, "prot": 26.0, "carb": 28.0, "fat": 36.0, "fib": 12.0},
    "turmeric": {"name": "Turmeric Powder", "category": "Pantry", "unit": "g", "price": 0.25, "cal": 354, "prot": 7.8, "carb": 65.0, "fat": 9.9, "fib": 21.0},
    "red_chili_powder": {"name": "Red Chili Powder", "category": "Pantry", "unit": "g", "price": 0.30, "cal": 314, "prot": 12.3, "carb": 56.6, "fat": 16.8, "fib": 27.2},
    "coriander_powder": {"name": "Coriander Powder", "category": "Pantry", "unit": "g", "price": 0.22, "cal": 298, "prot": 12.4, "carb": 55.0, "fat": 17.8, "fib": 41.9},
    "garam_masala": {"name": "Garam Masala", "category": "Pantry", "unit": "g", "price": 0.45, "cal": 379, "prot": 15.0, "carb": 48.0, "fat": 15.0, "fib": 25.0},
    "salt": {"name": "Salt", "category": "Pantry", "unit": "g", "price": 0.02, "cal": 0, "prot": 0.0, "carb": 0.0, "fat": 0.0, "fib": 0.0},
    "soy_sauce": {"name": "Soy Sauce", "category": "Pantry", "unit": "ml", "price": 0.20, "cal": 53, "prot": 8.0, "carb": 4.9, "fat": 0.6, "fib": 0.8},
    "tomato_sauce": {"name": "Tomato Puree", "category": "Pantry", "unit": "g", "price": 0.12, "cal": 38, "prot": 1.6, "carb": 7.3, "fat": 0.5, "fib": 1.9},
    "cashews": {"name": "Cashews", "category": "Pantry", "unit": "g", "price": 0.90, "cal": 553, "prot": 18.2, "carb": 30.2, "fat": 43.8, "fib": 3.3}
}

def match_ingredient(text):
    text_lower = text.lower()
    for ing_id, ing_data in canonical_ingredients.items():
        name_lower = ing_data['name'].lower()
        if ing_id in text_lower or name_lower in text_lower:
            return ing_id
    if "chicken" in text_lower: return "chicken_breast"
    if "oil" in text_lower: return "cooking_oil"
    if "chilli" in text_lower or "chili" in text_lower: return "green_chili"
    if "dahi" in text_lower or "yogurt" in text_lower: return "curd"
    if "paneer" in text_lower: return "paneer"
    if "rice" in text_lower: return "basmati_rice"
    if "egg" in text_lower: return "egg"
    if "fish" in text_lower: return "fish_fillet"
    if "meat" in text_lower or "mutton" in text_lower: return "mutton"
    if "beef" in text_lower: return "beef"
    if "garlic" in text_lower: return "garlic"
    if "ginger" in text_lower: return "ginger"
    if "potato" in text_lower or "aloo" in text_lower: return "potato"
    if "tomato" in text_lower: return "tomato"
    if "onion" in text_lower or "pyaz" in text_lower: return "onion"
    if "salt" in text_lower: return "salt"
    return "cooking_oil" # fallback staple

def detect_appliances(text):
    apps = set(["Stovetop"])
    t = text.lower()
    if any(w in t for w in ["pressure cooker", "whistle", "cooker"]): apps.add("Pressure Cooker")
    if any(w in t for w in ["bake", "oven", "preheat", "roast"]): apps.add("Oven")
    if any(w in t for w in ["air fry", "airfryer", "air fryer"]): apps.add("Air Fryer")
    if any(w in t for w in ["microwave", "mug"]): apps.add("Microwave")
    if any(w in t for w in ["blend", "puree", "grind", "mixer"]): apps.add("Blender")
    return list(apps)

def parse_steps_with_timers(instructions):
    raw_steps = [s.strip() for s in re.split(r'\.\s+|\n+|\r+', instructions) if len(s.strip()) > 10]
    if not raw_steps:
        raw_steps = ["Prepare ingredients and cook according to recipe."]
    
    parsed = []
    for idx, s in enumerate(raw_steps[:8], start=1):
        # Extract timer minutes if mentioned (e.g. "cook for 5 minutes" or "10 mins")
        match = re.search(r'(\d+)\s*(?:to\s*\d+\s*)?(?:minute|min|m\b)', s, re.I)
        timer_sec = int(match.group(1)) * 60 if match else 0
        if timer_sec > 1800: timer_sec = 1800 # cap timer at 30 min per step
        parsed.append({
            "step": idx,
            "instruction": s if s.endswith('.') else s + '.',
            "timer_sec": timer_sec
        })
    return parsed

parsed_recipes = []
seen_titles = set()

# -------------------------------------------------------------
# A. Ingest Indian Recipes from Archana's Kitchen CSV (up to 200)
# -------------------------------------------------------------
archana_csv = os.path.join(DATA_RAW, 'archana_kitchen_recipes.csv')
print(f"Ingesting Archana's Kitchen recipes from {archana_csv}...")
if os.path.exists(archana_csv):
    with open(archana_csv, 'r', encoding='utf-8-sig', errors='ignore') as f:
        reader = csv.DictReader(f)
        count = 0
        for row in reader:
            if count >= 200: break
            title = row.get('TranslatedRecipeName') or row.get('RecipeName')
            if not title or title in seen_titles: continue

            instructions = row.get('TranslatedInstructions') or row.get('Instructions') or ''
            ing_str = row.get('TranslatedIngredients') or row.get('Ingredients') or ''
            if len(instructions) < 20 or len(ing_str) < 10: continue

            prep = int(row.get('PrepTimeInMins') or 10)
            cook = int(row.get('CookTimeInMins') or 20)
            servings = int(row.get('Servings') or 2)
            if prep > 60: prep = 15
            if cook > 90: cook = 25
            if servings <= 0 or servings > 12: servings = 2

            course = row.get('Course', 'Lunch')
            meal_type = "Lunch"
            if any(k in course.lower() for k in ["breakfast", "brunch", "morning"]): meal_type = "Breakfast"
            elif any(k in course.lower() for k in ["snack", "appetizer", "starter"]): meal_type = "Snack"
            elif any(k in course.lower() for k in ["dinner", "main"]): meal_type = "Dinner"

            diet = row.get('Diet', 'Vegetarian')
            diet_type = "Vegetarian"
            if "vegan" in diet.lower(): diet_type = "Vegan"
            elif "egg" in diet.lower(): diet_type = "Eggetarian"
            elif "non" in diet.lower() or "chicken" in title.lower() or "fish" in title.lower() or "mutton" in title.lower(): diet_type = "Non-Veg"

            # Parse ingredients
            items = [i.strip() for i in ing_str.split(',') if len(i.strip()) > 2]
            rec_ingredients = []
            for item in items[:8]:
                matched_id = match_ingredient(item)
                # default quantity heuristic: 100g or 1 pc
                unit = canonical_ingredients[matched_id]['unit']
                qty = 100.0 if unit in ['g', 'ml'] else 2.0
                rec_ingredients.append({
                    "id": matched_id,
                    "qty": qty,
                    "unit": unit
                })

            if not rec_ingredients: continue

            seen_titles.add(title)
            recipe_id = "ak_" + re.sub(r'[^a-zA-Z0-9_]', '_', title.lower())[:30]

            parsed_recipes.append({
                "id": recipe_id,
                "title": title[:60],
                "description": f"Traditional {row.get('Cuisine', 'Indian')} {meal_type.lower()} prepared in {prep+cook} minutes.",
                "cuisine": "Indian",
                "region": row.get('Cuisine', 'Indian'),
                "meal_type": meal_type,
                "diet_type": diet_type,
                "base_servings": servings,
                "prep_min": prep,
                "cook_min": cook,
                "appliances": detect_appliances(instructions),
                "ingredients": rec_ingredients,
                "steps": parse_steps_with_timers(instructions)
            })
            count += 1
    print(f"  -> Ingested {count} Indian recipes from Archana's Kitchen.")

# -------------------------------------------------------------
# B. Ingest International Recipes from TheMealDB (up to 120)
# -------------------------------------------------------------
mealdb_json = os.path.join(DATA_RAW, 'themealdb_international_recipes.json')
print(f"Ingesting International recipes from {mealdb_json}...")
if os.path.exists(mealdb_json):
    with open(mealdb_json, 'r', encoding='utf-8') as f:
        meals = json.load(f)
        count = 0
        for m in meals:
            if count >= 120: break
            title = m.get('strMeal')
            if not title or title in seen_titles: continue

            instructions = m.get('strInstructions') or ''
            area = m.get('strArea', 'International')
            cat = m.get('strCategory', 'Main')

            # Identify diet
            diet_type = "Non-Veg"
            if cat in ['Vegetarian', 'Vegan']: diet_type = cat
            elif cat in ['Dessert', 'Breakfast']: diet_type = "Vegetarian"

            meal_type = "Dinner"
            if cat == 'Breakfast': meal_type = "Breakfast"
            elif cat in ['Starter', 'Side', 'Snack']: meal_type = "Snack"
            elif count % 2 == 0: meal_type = "Lunch"

            # Parse ingredients (strIngredient1 .. 20)
            rec_ingredients = []
            for i in range(1, 21):
                ing_name = m.get(f'strIngredient{i}')
                if not ing_name or not ing_name.strip(): continue
                matched_id = match_ingredient(ing_name)
                unit = canonical_ingredients[matched_id]['unit']
                qty = 80.0 if unit in ['g', 'ml'] else 2.0
                rec_ingredients.append({
                    "id": matched_id,
                    "qty": qty,
                    "unit": unit
                })

            if not rec_ingredients: continue

            seen_titles.add(title)
            recipe_id = "intl_" + re.sub(r'[^a-zA-Z0-9_]', '_', title.lower())[:30]

            parsed_recipes.append({
                "id": recipe_id,
                "title": title[:60],
                "description": f"Delicious {area} {cat.lower()} featuring {rec_ingredients[0]['id'].replace('_', ' ')}.",
                "cuisine": "International",
                "region": area,
                "meal_type": meal_type,
                "diet_type": diet_type,
                "base_servings": 2,
                "prep_min": 12,
                "cook_min": 25,
                "appliances": detect_appliances(instructions),
                "ingredients": rec_ingredients[:8],
                "steps": parse_steps_with_timers(instructions)
            })
            count += 1
    print(f"  -> Ingested {count} International recipes from TheMealDB.")

# Build complete seed package
ingredients_list = []
for ing_id, ing in canonical_ingredients.items():
    ingredients_list.append({
        "id": ing_id,
        "name": ing['name'],
        "category": ing['category'],
        "unit": ing['unit'],
        "price": ing['price'],
        "cal": ing['cal'],
        "prot": ing['prot'],
        "carb": ing['carb'],
        "fat": ing['fat'],
        "fib": ing['fib']
    })

seed_package = {
    "version": 2,
    "ingredients": ingredients_list,
    "recipes": parsed_recipes,
    "appliances_master": ["Stovetop", "Pressure Cooker", "Oven", "Air Fryer", "Microwave", "Blender"],
    "dietary_types_master": ["Vegetarian", "Vegan", "Non-Veg", "Eggetarian", "Mixed"]
}

with open(OUTPUT_SEED, 'w', encoding='utf-8') as f:
    json.dump(seed_package, f, indent=2)

print(f"\n[ETL Complete] Built {OUTPUT_SEED} with {len(ingredients_list)} ingredients and {len(parsed_recipes)} full recipes!")
