"""
Rebuild tadka_seed_data.json keeping only the 32 curated good recipes.
Strips all 288 broken scraped recipes with empty ingredientId fields.
"""
import json

INPUT = 'assets/data/tadka_seed_data.json'
OUTPUT = 'assets/data/tadka_seed_data.json'

with open(INPUT, encoding='utf-8') as f:
    data = json.load(f)

recipes = data['recipes']
ingredients = data['ingredients']
ing_ids = {i['id'] for i in ingredients}

good_recipes = []
removed = 0

for r in recipes:
    ings = r.get('ingredients', [])
    # Keep recipe only if all ingredient IDs are non-empty and in DB
    has_empty = any(ing.get('id', '') == '' for ing in ings)
    all_valid = all(ing.get('id', '') in ing_ids for ing in ings)
    
    if not has_empty and all_valid and len(ings) > 0:
        good_recipes.append(r)
    else:
        removed += 1

data['recipes'] = good_recipes
data['version'] = 3  # bump version to force re-seed if needed

with open(OUTPUT, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=2, ensure_ascii=False)

print(f"Done. Kept {len(good_recipes)} recipes, removed {removed} broken recipes.")
print(f"Ingredients: {len(ingredients)}")

from collections import Counter
mt = Counter(r.get('meal_type', '?') for r in good_recipes)
dt = Counter(r.get('diet_type', '?') for r in good_recipes)
print(f"Meal types: {dict(mt)}")
print(f"Diet types: {dict(dt)}")
