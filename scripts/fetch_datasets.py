import os
import json
import urllib.request
import string
import time

RAW_DIR = os.path.join('data', 'raw')
os.makedirs(RAW_DIR, exist_ok=True)

manifest = {
    "version": 1,
    "fetched_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    "datasets": {}
}

# 1. Fetch Archana's Kitchen Dataset
archana_url = "https://raw.githubusercontent.com/kanishk307/IndianFoodDatasetGeneration/main/Dataset/IndianFoodDatasetCSV.csv"
archana_path = os.path.join(RAW_DIR, "archana_kitchen_recipes.csv")
print(f"[1/4] Fetching Archana's Kitchen dataset from {archana_url}...")
try:
    req = urllib.request.Request(archana_url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req) as resp, open(archana_path, 'wb') as f:
        f.write(resp.read())
    file_size_mb = os.path.getsize(archana_path) / (1024 * 1024)
    print(f"  -> Saved Archana's Kitchen dataset: {archana_path} ({file_size_mb:.2f} MB)")
    manifest["datasets"]["archana_kitchen"] = {
        "file": "archana_kitchen_recipes.csv",
        "source": archana_url,
        "description": "6000+ Indian Food Recipes scraped from Archana's Kitchen with prep/cook time, ingredients, and instructions",
        "size_mb": round(file_size_mb, 2)
    }
except Exception as e:
    print(f"  -> Failed to fetch Archana's Kitchen: {e}")

# 2. Fetch IFCT 2017 Nutrition Dataset
ifct_url = "https://raw.githubusercontent.com/ifct2017/compositions/master/compositions/index.csv"
ifct_path = os.path.join(RAW_DIR, "ifct_2017_nutrition.csv")
print(f"\n[2/4] Fetching IFCT 2017 Nutrition Database from {ifct_url}...")
try:
    req = urllib.request.Request(ifct_url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req) as resp, open(ifct_path, 'wb') as f:
        f.write(resp.read())
    file_size_mb = os.path.getsize(ifct_path) / (1024 * 1024)
    print(f"  -> Saved IFCT 2017 dataset: {ifct_path} ({file_size_mb:.2f} MB)")
    manifest["datasets"]["ifct_2017"] = {
        "file": "ifct_2017_nutrition.csv",
        "source": ifct_url,
        "description": "ICMR - National Institute of Nutrition (NIN) Indian Food Composition Tables 2017 with macronutrients & micronutrients",
        "size_mb": round(file_size_mb, 2)
    }
except Exception as e:
    print(f"  -> Failed to fetch IFCT 2017: {e}")

# 3. Fetch International Recipes Dataset (TheMealDB global meals)
intl_path = os.path.join(RAW_DIR, "themealdb_international_recipes.json")
print("\n[3/4] Fetching International Recipes dataset (TheMealDB)...")
all_intl_meals = []
seen_meal_ids = set()

for char in string.ascii_lowercase:
    url = f"https://www.themealdb.com/api/json/v1/1/search.php?f={char}"
    try:
        req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
        with urllib.request.urlopen(req) as resp:
            data = json.loads(resp.read().decode('utf-8'))
            meals = data.get('meals')
            if meals:
                for meal in meals:
                    if meal['idMeal'] not in seen_meal_ids:
                        seen_meal_ids.add(meal['idMeal'])
                        all_intl_meals.append(meal)
    except Exception as e:
        pass
    time.sleep(0.05)

with open(intl_path, 'w', encoding='utf-8') as f:
    json.dump(all_intl_meals, f, indent=2)

file_size_kb = os.path.getsize(intl_path) / 1024
print(f"  -> Saved {len(all_intl_meals)} international recipes to {intl_path} ({file_size_kb:.1f} KB)")
manifest["datasets"]["international_recipes"] = {
    "file": "themealdb_international_recipes.json",
    "source": "https://www.themealdb.com/api.php",
    "description": "Public domain international recipes covering Italian, Mexican, French, American, Japanese, Chinese, etc.",
    "count": len(all_intl_meals),
    "size_kb": round(file_size_kb, 1)
}

# 4. Fetch USDA FoodData Central reference values
usda_url = "https://raw.githubusercontent.com/alyssaq/usda-food-database/master/food.json"
usda_path = os.path.join(RAW_DIR, "usda_food_nutrition.json")
print(f"\n[4/4] Fetching USDA Food Data reference from {usda_url}...")
try:
    req = urllib.request.Request(usda_url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req) as resp, open(usda_path, 'wb') as f:
        f.write(resp.read())
    file_size_mb = os.path.getsize(usda_path) / (1024 * 1024)
    print(f"  -> Saved USDA dataset: {usda_path} ({file_size_mb:.2f} MB)")
    manifest["datasets"]["usda_nutrition"] = {
        "file": "usda_food_nutrition.json",
        "source": usda_url,
        "description": "USDA National Nutrient Database reference entries for common foods & ingredients",
        "size_mb": round(file_size_mb, 2)
    }
except Exception as e:
    print(f"  -> Failed to fetch USDA: {e}")

# Save Manifest
manifest_path = os.path.join(RAW_DIR, "dataset_manifest.json")
with open(manifest_path, 'w', encoding='utf-8') as f:
    json.dump(manifest, f, indent=2)

print(f"\n[Done] All datasets downloaded and manifest written to {manifest_path}!")
