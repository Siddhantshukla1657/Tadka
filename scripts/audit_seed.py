import json

with open('assets/data/tadka_seed_data.json', encoding='utf-8') as f:
    data = json.load(f)

recipes = data['recipes']
ing_ids = {i['id'] for i in data['ingredients']}

empty_id = []
good = []
bad_qty = []

for r in recipes:
    ings = r.get('ingredients', [])
    has_empty = any(ing.get('id','') == '' for ing in ings)
    all_qty_ok = all(ing.get('qty', 0) > 0 for ing in ings)

    if has_empty:
        empty_id.append(r['title'])
    elif not all_qty_ok:
        bad_qty.append(r['title'])
    else:
        good.append(r)

print(f'Total Recipes in Seed: {len(recipes)}')
print(f'Good (valid IDs, non-zero qty): {len(good)}')
print(f'Has empty string ingredient IDs: {len(empty_id)}')
print(f'Has zero/missing qty: {len(bad_qty)}')

from collections import Counter
c_cuisines = Counter(r.get('cuisine') for r in good)
c_meals = Counter(r.get('meal_type') for r in good)
c_diets = Counter(r.get('diet_type') for r in good)

print('\nCuisine breakdown:', dict(c_cuisines))
print('Meal type breakdown:', dict(c_meals))
print('Diet type breakdown:', dict(c_diets))

