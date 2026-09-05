import csv
import json
import os
import re
from collections import OrderedDict

RAW_DIR = "data/raw"
ARCHANA_CSV = os.path.join(RAW_DIR, "archana_kitchen_recipes.csv")
CURRENT_SEED = "assets/data/tadka_seed_data.json"
TARGET_SEED = "assets/data/tadka_seed_data.json"

# Master Canonical Ingredients (100 core ingredients with IFCT 2017 macro nutrition & INR reference prices)
canonical_ingredients = OrderedDict([
    # Produce & Vegetables
    ("onion", {"name": "Onion (Pyaz)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 40.0, "prot": 1.1, "carb": 9.3, "fat": 0.1, "fib": 1.7}),
    ("tomato", {"name": "Tomato (Tamatar)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 18.0, "prot": 0.9, "carb": 3.9, "fat": 0.2, "fib": 1.2}),
    ("potato", {"name": "Potato (Aloo)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 77.0, "prot": 2.0, "carb": 17.5, "fat": 0.1, "fib": 2.2}),
    ("ginger", {"name": "Ginger (Adrak)", "category": "Produce", "unit": "g", "price": 0.12, "cal": 80.0, "prot": 1.8, "carb": 17.8, "fat": 0.8, "fib": 2.0}),
    ("garlic", {"name": "Garlic (Lahsun)", "category": "Produce", "unit": "g", "price": 0.15, "cal": 149.0, "prot": 6.4, "carb": 33.1, "fat": 0.5, "fib": 2.1}),
    ("green_chili", {"name": "Green Chili (Hari Mirch)", "category": "Produce", "unit": "g", "price": 0.08, "cal": 40.0, "prot": 2.0, "carb": 8.8, "fat": 0.2, "fib": 1.5}),
    ("coriander_leaves", {"name": "Coriander Leaves (Dhania)", "category": "Produce", "unit": "g", "price": 0.10, "cal": 23.0, "prot": 2.1, "carb": 3.7, "fat": 0.5, "fib": 2.8}),
    ("spinach", {"name": "Spinach (Palak)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 23.0, "prot": 2.9, "carb": 3.6, "fat": 0.4, "fib": 2.2}),
    ("cauliflower", {"name": "Cauliflower (Gobi)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 25.0, "prot": 1.9, "carb": 5.0, "fat": 0.3, "fib": 2.0}),
    ("cabbage", {"name": "Cabbage (Patta Gobi)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 25.0, "prot": 1.3, "carb": 5.8, "fat": 0.1, "fib": 2.5}),
    ("bell_pepper", {"name": "Bell Pepper / Capsicum (Shimla Mirch)", "category": "Produce", "unit": "g", "price": 0.06, "cal": 20.0, "prot": 0.9, "carb": 4.6, "fat": 0.2, "fib": 1.7}),
    ("carrot", {"name": "Carrot (Gajar)", "category": "Produce", "unit": "g", "price": 0.05, "cal": 41.0, "prot": 0.9, "carb": 9.6, "fat": 0.2, "fib": 2.8}),
    ("green_peas", {"name": "Green Peas (Matar)", "category": "Produce", "unit": "g", "price": 0.07, "cal": 81.0, "prot": 5.4, "carb": 14.5, "fat": 0.4, "fib": 5.7}),
    ("cucumber", {"name": "Cucumber (Kheera)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 15.0, "prot": 0.7, "carb": 3.6, "fat": 0.1, "fib": 0.5}),
    ("lemon", {"name": "Lemon (Nimbu)", "category": "Produce", "unit": "pc", "price": 5.00, "cal": 29.0, "prot": 1.1, "carb": 9.3, "fat": 0.3, "fib": 2.8}),
    ("curry_leaves", {"name": "Curry Leaves (Kadi Patta)", "category": "Produce", "unit": "g", "price": 0.15, "cal": 108.0, "prot": 6.1, "carb": 18.7, "fat": 1.0, "fib": 6.4}),
    ("mushroom", {"name": "Button Mushroom", "category": "Produce", "unit": "g", "price": 0.18, "cal": 22.0, "prot": 3.1, "carb": 3.3, "fat": 0.3, "fib": 1.0}),
    ("avocado", {"name": "Avocado", "category": "Produce", "unit": "g", "price": 0.25, "cal": 160.0, "prot": 2.0, "carb": 8.5, "fat": 14.7, "fib": 6.7}),
    ("brinjal", {"name": "Eggplant / Brinjal (Baingan)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 25.0, "prot": 1.0, "carb": 6.0, "fat": 0.2, "fib": 3.0}),
    ("bhindi", {"name": "Okra / Ladyfinger (Bhindi)", "category": "Produce", "unit": "g", "price": 0.05, "cal": 33.0, "prot": 1.9, "carb": 7.5, "fat": 0.2, "fib": 3.2}),
    ("karela", {"name": "Bitter Gourd (Karela)", "category": "Produce", "unit": "g", "price": 0.05, "cal": 17.0, "prot": 1.0, "carb": 3.7, "fat": 0.2, "fib": 2.8}),
    ("lauki", {"name": "Bottle Gourd (Lauki / Doodhi)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 14.0, "prot": 0.6, "carb": 3.4, "fat": 0.1, "fib": 0.5}),
    ("ridge_gourd", {"name": "Ridge Gourd (Turai)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 18.0, "prot": 1.2, "carb": 3.4, "fat": 0.2, "fib": 0.5}),
    ("methi_leaves", {"name": "Fresh Fenugreek Leaves (Methi)", "category": "Produce", "unit": "g", "price": 0.06, "cal": 49.0, "prot": 4.4, "carb": 6.0, "fat": 0.9, "fib": 1.1}),
    ("mint_leaves", {"name": "Fresh Mint (Pudina)", "category": "Produce", "unit": "g", "price": 0.10, "cal": 44.0, "prot": 3.3, "carb": 8.4, "fat": 0.7, "fib": 6.8}),
    ("french_beans", {"name": "French Beans", "category": "Produce", "unit": "g", "price": 0.06, "cal": 31.0, "prot": 1.8, "carb": 7.0, "fat": 0.2, "fib": 2.7}),
    ("drumstick", {"name": "Drumstick (Sahjan)", "category": "Produce", "unit": "g", "price": 0.06, "cal": 37.0, "prot": 2.1, "carb": 8.5, "fat": 0.2, "fib": 3.2}),
    ("radish", {"name": "Radish (Mooli)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 16.0, "prot": 0.7, "carb": 3.4, "fat": 0.1, "fib": 1.6}),
    ("beetroot", {"name": "Beetroot (Chukandar)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 43.0, "prot": 1.6, "carb": 9.6, "fat": 0.2, "fib": 2.8}),
    ("pumpkin", {"name": "Pumpkin (Kaddu)", "category": "Produce", "unit": "g", "price": 0.03, "cal": 26.0, "prot": 1.0, "carb": 6.5, "fat": 0.1, "fib": 0.5}),
    ("sweet_potato", {"name": "Sweet Potato (Shakarkand)", "category": "Produce", "unit": "g", "price": 0.05, "cal": 86.0, "prot": 1.6, "carb": 20.1, "fat": 0.1, "fib": 3.0}),
    ("raw_banana", {"name": "Raw Banana (Kachha Kela)", "category": "Produce", "unit": "g", "price": 0.04, "cal": 89.0, "prot": 1.1, "carb": 22.8, "fat": 0.3, "fib": 2.6}),
    ("fresh_coconut", {"name": "Fresh Grated Coconut (Nariyal)", "category": "Produce", "unit": "g", "price": 0.10, "cal": 354.0, "prot": 3.3, "carb": 15.2, "fat": 33.5, "fib": 9.0}),

    # Dairy & Plant Milks
    ("paneer", {"name": "Paneer (Cottage Cheese)", "category": "Dairy", "unit": "g", "price": 0.38, "cal": 265.0, "prot": 18.3, "carb": 1.2, "fat": 20.8, "fib": 0.0}),
    ("tofu", {"name": "Tofu", "category": "Dairy", "unit": "g", "price": 0.25, "cal": 76.0, "prot": 8.0, "carb": 1.9, "fat": 4.8, "fib": 0.3}),
    ("curd", {"name": "Curd / Yogurt (Dahi)", "category": "Dairy", "unit": "g", "price": 0.06, "cal": 60.0, "prot": 3.5, "carb": 4.7, "fat": 3.3, "fib": 0.0}),
    ("milk", {"name": "Cow Milk", "category": "Dairy", "unit": "ml", "price": 0.06, "cal": 61.0, "prot": 3.2, "carb": 4.8, "fat": 3.4, "fib": 0.0}),
    ("butter", {"name": "Butter (Makhan)", "category": "Dairy", "unit": "g", "price": 0.55, "cal": 717.0, "prot": 0.9, "carb": 0.1, "fat": 81.1, "fib": 0.0}),
    ("ghee", {"name": "Desi Ghee", "category": "Dairy", "unit": "g", "price": 0.65, "cal": 900.0, "prot": 0.0, "carb": 0.0, "fat": 99.5, "fib": 0.0}),
    ("cheese_cheddar", {"name": "Cheese (Cheddar / Mozzarella)", "category": "Dairy", "unit": "g", "price": 0.60, "cal": 402.0, "prot": 25.0, "carb": 1.3, "fat": 33.0, "fib": 0.0}),
    ("fresh_cream", {"name": "Fresh Cream (Malai)", "category": "Dairy", "unit": "g", "price": 0.30, "cal": 195.0, "prot": 2.7, "carb": 3.7, "fat": 19.0, "fib": 0.0}),
    ("coconut_milk", {"name": "Coconut Milk", "category": "Dairy", "unit": "ml", "price": 0.15, "cal": 230.0, "prot": 2.3, "carb": 5.5, "fat": 24.0, "fib": 2.2}),

    # Meat, Poultry & Seafood
    ("chicken_breast", {"name": "Chicken (Curry Cut / Breast)", "category": "Meat", "unit": "g", "price": 0.28, "cal": 165.0, "prot": 31.0, "carb": 0.0, "fat": 3.6, "fib": 0.0}),
    ("egg", {"name": "Egg (Anda)", "category": "Meat", "unit": "pc", "price": 7.00, "cal": 72.0, "prot": 6.3, "carb": 0.4, "fat": 4.8, "fib": 0.0}),
    ("fish_fillet", {"name": "Fish Fillet / Pieces", "category": "Meat", "unit": "g", "price": 0.35, "cal": 105.0, "prot": 22.0, "carb": 0.0, "fat": 1.5, "fib": 0.0}),
    ("mutton", {"name": "Mutton / Goat Meat", "category": "Meat", "unit": "g", "price": 0.75, "cal": 294.0, "prot": 25.0, "carb": 0.0, "fat": 21.0, "fib": 0.0}),
    ("prawns", {"name": "Prawns / Shrimp", "category": "Meat", "unit": "g", "price": 0.50, "cal": 85.0, "prot": 18.0, "carb": 0.2, "fat": 1.0, "fib": 0.0}),

    # Grains, Pulses & Flours
    ("basmati_rice", {"name": "Basmati Rice", "category": "Grains", "unit": "g", "price": 0.08, "cal": 350.0, "prot": 6.8, "carb": 78.0, "fat": 0.6, "fib": 1.3}),
    ("brown_rice", {"name": "Brown Rice", "category": "Grains", "unit": "g", "price": 0.10, "cal": 360.0, "prot": 7.5, "carb": 76.0, "fat": 2.5, "fib": 3.5}),
    ("atta", {"name": "Whole Wheat Flour (Atta)", "category": "Grains", "unit": "g", "price": 0.045, "cal": 340.0, "prot": 12.0, "carb": 72.0, "fat": 1.7, "fib": 10.7}),
    ("maida", {"name": "Refined Flour (Maida)", "category": "Grains", "unit": "g", "price": 0.045, "cal": 364.0, "prot": 10.0, "carb": 76.0, "fat": 1.0, "fib": 2.7}),
    ("besan", {"name": "Gram Flour (Besan)", "category": "Grains", "unit": "g", "price": 0.09, "cal": 387.0, "prot": 22.4, "carb": 57.8, "fat": 6.7, "fib": 10.8}),
    ("suji", {"name": "Semolina / Rava (Suji)", "category": "Grains", "unit": "g", "price": 0.05, "cal": 360.0, "prot": 12.7, "carb": 72.8, "fat": 1.0, "fib": 3.9}),
    ("ragi_flour", {"name": "Finger Millet Flour (Ragi)", "category": "Grains", "unit": "g", "price": 0.06, "cal": 328.0, "prot": 7.3, "carb": 72.0, "fat": 1.3, "fib": 11.5}),
    ("rice_flour", {"name": "Rice Flour (Chawal ka Atta)", "category": "Grains", "unit": "g", "price": 0.06, "cal": 366.0, "prot": 6.0, "carb": 80.0, "fat": 1.4, "fib": 2.4}),
    ("pasta", {"name": "Durum Wheat Pasta", "category": "Grains", "unit": "g", "price": 0.12, "cal": 371.0, "prot": 13.0, "carb": 74.0, "fat": 1.5, "fib": 3.2}),
    ("oats", {"name": "Rolled Oats", "category": "Grains", "unit": "g", "price": 0.16, "cal": 389.0, "prot": 16.9, "carb": 66.3, "fat": 6.9, "fib": 10.6}),
    ("poha", {"name": "Flattened Rice (Poha)", "category": "Grains", "unit": "g", "price": 0.06, "cal": 353.0, "prot": 6.6, "carb": 77.0, "fat": 1.2, "fib": 2.0}),
    ("vermicelli", {"name": "Vermicelli (Semiya)", "category": "Grains", "unit": "g", "price": 0.06, "cal": 360.0, "prot": 10.0, "carb": 78.0, "fat": 1.0, "fib": 2.5}),
    ("toor_dal", {"name": "Toor Dal (Arhar Dal / Tuvar)", "category": "Grains", "unit": "g", "price": 0.14, "cal": 343.0, "prot": 22.3, "carb": 60.4, "fat": 1.7, "fib": 15.0}),
    ("moong_dal", {"name": "Yellow Moong Dal", "category": "Grains", "unit": "g", "price": 0.12, "cal": 348.0, "prot": 24.5, "carb": 59.9, "fat": 1.2, "fib": 8.2}),
    ("chana_dal", {"name": "Chana Dal (Bengal Gram)", "category": "Grains", "unit": "g", "price": 0.10, "cal": 372.0, "prot": 20.8, "carb": 59.8, "fat": 5.6, "fib": 15.3}),
    ("urad_dal", {"name": "White Urad Dal", "category": "Grains", "unit": "g", "price": 0.13, "cal": 347.0, "prot": 24.0, "carb": 59.6, "fat": 1.4, "fib": 9.8}),
    ("masoor_dal", {"name": "Red Lentils (Masoor Dal)", "category": "Grains", "unit": "g", "price": 0.11, "cal": 352.0, "prot": 25.1, "carb": 60.1, "fat": 1.0, "fib": 10.7}),
    ("chickpeas", {"name": "White Chickpeas (Kabuli Chana)", "category": "Grains", "unit": "g", "price": 0.14, "cal": 364.0, "prot": 19.3, "carb": 60.6, "fat": 6.0, "fib": 17.4}),
    ("kala_chana", {"name": "Black Chickpeas (Kala Chana)", "category": "Grains", "unit": "g", "price": 0.10, "cal": 360.0, "prot": 20.0, "carb": 58.0, "fat": 5.0, "fib": 16.0}),
    ("rajma", {"name": "Kidney Beans (Rajma)", "category": "Grains", "unit": "g", "price": 0.15, "cal": 333.0, "prot": 24.0, "carb": 60.0, "fat": 0.8, "fib": 24.9}),
    ("peanuts", {"name": "Peanuts (Groundnuts / Moongfali)", "category": "Grains", "unit": "g", "price": 0.14, "cal": 567.0, "prot": 25.8, "carb": 16.1, "fat": 49.2, "fib": 8.5}),
    ("bread", {"name": "Whole Wheat Bread", "category": "Grains", "unit": "pc", "price": 3.00, "cal": 75.0, "prot": 3.5, "carb": 13.0, "fat": 1.0, "fib": 1.9}),

    # Spices, Oils & Pantry
    ("cooking_oil", {"name": "Cooking Oil (Sunflower / Groundnut / Mustard)", "category": "Pantry", "unit": "ml", "price": 0.15, "cal": 884.0, "prot": 0.0, "carb": 0.0, "fat": 100.0, "fib": 0.0}),
    ("cumin_seeds", {"name": "Cumin Seeds (Jeera)", "category": "Pantry", "unit": "g", "price": 0.35, "cal": 375.0, "prot": 17.8, "carb": 44.2, "fat": 22.3, "fib": 10.5}),
    ("mustard_seeds", {"name": "Mustard Seeds (Rai / Sarson)", "category": "Pantry", "unit": "g", "price": 0.18, "cal": 508.0, "prot": 26.0, "carb": 28.0, "fat": 36.0, "fib": 12.0}),
    ("turmeric", {"name": "Turmeric Powder (Haldi)", "category": "Pantry", "unit": "g", "price": 0.25, "cal": 354.0, "prot": 7.8, "carb": 65.0, "fat": 10.0, "fib": 21.0}),
    ("red_chili_powder", {"name": "Red Chili Powder (Lal Mirch)", "category": "Pantry", "unit": "g", "price": 0.30, "cal": 318.0, "prot": 12.0, "carb": 56.6, "fat": 17.3, "fib": 27.2}),
    ("coriander_powder", {"name": "Coriander Powder (Dhania Powder)", "category": "Pantry", "unit": "g", "price": 0.25, "cal": 298.0, "prot": 12.4, "carb": 55.0, "fat": 17.8, "fib": 41.9}),
    ("cumin_powder", {"name": "Cumin Powder (Jeera Powder)", "category": "Pantry", "unit": "g", "price": 0.35, "cal": 375.0, "prot": 17.8, "carb": 44.2, "fat": 22.3, "fib": 10.5}),
    ("garam_masala", {"name": "Garam Masala", "category": "Pantry", "unit": "g", "price": 0.45, "cal": 379.0, "prot": 15.0, "carb": 48.0, "fat": 15.0, "fib": 25.0}),
    ("asafoetida", {"name": "Asafoetida (Hing)", "category": "Pantry", "unit": "g", "price": 1.20, "cal": 297.0, "prot": 4.0, "carb": 67.8, "fat": 1.0, "fib": 4.1}),
    ("kasuri_methi", {"name": "Dried Fenugreek (Kasuri Methi)", "category": "Pantry", "unit": "g", "price": 0.50, "cal": 323.0, "prot": 23.0, "carb": 58.0, "fat": 6.4, "fib": 24.6}),
    ("salt", {"name": "Salt", "category": "Pantry", "unit": "g", "price": 0.02, "cal": 0.0, "prot": 0.0, "carb": 0.0, "fat": 0.0, "fib": 0.0}),
    ("sugar", {"name": "Sugar / Cheeni", "category": "Pantry", "unit": "g", "price": 0.05, "cal": 387.0, "prot": 0.0, "carb": 100.0, "fat": 0.0, "fib": 0.0}),
    ("jaggery", {"name": "Jaggery (Gud)", "category": "Pantry", "unit": "g", "price": 0.07, "cal": 383.0, "prot": 0.4, "carb": 98.0, "fat": 0.1, "fib": 0.0}),
    ("tamarind", {"name": "Tamarind Paste (Imli)", "category": "Pantry", "unit": "g", "price": 0.15, "cal": 239.0, "prot": 2.8, "carb": 62.5, "fat": 0.6, "fib": 5.1}),
    ("amchur", {"name": "Dry Mango Powder (Amchur)", "category": "Pantry", "unit": "g", "price": 0.40, "cal": 348.0, "prot": 3.0, "carb": 80.0, "fat": 1.5, "fib": 9.0}),
    ("chaat_masala", {"name": "Chaat Masala", "category": "Pantry", "unit": "g", "price": 0.45, "cal": 190.0, "prot": 6.0, "carb": 35.0, "fat": 3.0, "fib": 8.0}),
    ("sambar_powder", {"name": "Sambar / Rasam Powder", "category": "Pantry", "unit": "g", "price": 0.40, "cal": 320.0, "prot": 14.0, "carb": 52.0, "fat": 6.0, "fib": 15.0}),
    ("cardamom", {"name": "Cardamom (Elaichi)", "category": "Pantry", "unit": "g", "price": 3.50, "cal": 311.0, "prot": 10.8, "carb": 68.5, "fat": 6.7, "fib": 28.0}),
    ("cloves", {"name": "Cloves (Laung)", "category": "Pantry", "unit": "g", "price": 1.50, "cal": 274.0, "prot": 6.0, "carb": 65.5, "fat": 13.0, "fib": 33.9}),
    ("cinnamon", {"name": "Cinnamon (Dalchini)", "category": "Pantry", "unit": "g", "price": 0.80, "cal": 247.0, "prot": 4.0, "carb": 80.6, "fat": 1.2, "fib": 53.1}),
    ("black_pepper", {"name": "Black Pepper", "category": "Pantry", "unit": "g", "price": 0.80, "cal": 251.0, "prot": 10.4, "carb": 64.0, "fat": 3.3, "fib": 25.3}),
    ("fennel_seeds", {"name": "Fennel Seeds (Saunf)", "category": "Pantry", "unit": "g", "price": 0.35, "cal": 345.0, "prot": 15.8, "carb": 52.3, "fat": 14.9, "fib": 39.8}),
    ("carom_seeds", {"name": "Carom Seeds (Ajwain)", "category": "Pantry", "unit": "g", "price": 0.35, "cal": 305.0, "prot": 16.0, "carb": 43.0, "fat": 25.0, "fib": 39.0}),
    ("sesame_seeds", {"name": "Sesame Seeds (Til)", "category": "Pantry", "unit": "g", "price": 0.25, "cal": 573.0, "prot": 17.7, "carb": 23.4, "fat": 49.7, "fib": 11.8}),
    ("cashews", {"name": "Cashews (Kaju)", "category": "Pantry", "unit": "g", "price": 0.90, "cal": 553.0, "prot": 18.2, "carb": 30.2, "fat": 43.8, "fib": 3.3}),
    ("almonds", {"name": "Almonds (Badam)", "category": "Pantry", "unit": "g", "price": 0.95, "cal": 579.0, "prot": 21.2, "carb": 21.6, "fat": 49.9, "fib": 12.5}),
    ("raisins", {"name": "Raisins (Kishmish)", "category": "Pantry", "unit": "g", "price": 0.40, "cal": 299.0, "prot": 3.1, "carb": 79.2, "fat": 0.5, "fib": 3.7}),
    ("dry_red_chili", {"name": "Dry Red Chillies", "category": "Pantry", "unit": "g", "price": 0.30, "cal": 324.0, "prot": 10.6, "carb": 69.9, "fat": 5.8, "fib": 28.7}),
    ("soy_sauce", {"name": "Soy Sauce", "category": "Pantry", "unit": "ml", "price": 0.20, "cal": 53.0, "prot": 8.0, "carb": 4.9, "fat": 0.6, "fib": 0.8}),
    ("tomato_sauce", {"name": "Tomato Puree", "category": "Pantry", "unit": "g", "price": 0.12, "cal": 38.0, "prot": 1.6, "carb": 7.3, "fat": 0.5, "fib": 1.9}),
])

# Priority-Ordered Ingredient Lookup Rules (Specific multi-word phrases come FIRST)
lookup_rules = [
    # Specific Flours & Grains (Before generic rice, wheat, etc.)
    (r'\b(rice flour|chawal ka atta)\b', 'rice_flour'),
    (r'\b(ragi flour|finger millet flour|ragi)\b', 'ragi_flour'),
    (r'\b(wheat flour|atta|gehun ka atta)\b', 'atta'),
    (r'\b(gram flour|besan|chickpea flour)\b', 'besan'),
    (r'\b(suji|sooji|rava|semolina)\b', 'suji'),
    (r'\b(maida|all purpose flour)\b', 'maida'),
    (r'\b(poha|aval|flattened rice)\b', 'poha'),
    (r'\b(vermicelli|semiya|sewai)\b', 'vermicelli'),
    (r'\b(oats|oatmeal)\b', 'oats'),
    (r'\b(brown rice)\b', 'brown_rice'),
    (r'\b(basmati rice|rice|chawal)\b', 'basmati_rice'),
    (r'\b(pasta|macaroni|spaghetti|noodles)\b', 'pasta'),
    (r'\b(bread|sandwich bread)\b', 'bread'),

    # Specific Dals & Legumes
    (r'\b(toor dal|arhar dal|tuvar dal|tuvar)\b', 'toor_dal'),
    (r'\b(moong dal|mung dal|yellow moong)\b', 'moong_dal'),
    (r'\b(chana dal|bengal gram)\b', 'chana_dal'),
    (r'\b(urad dal|black gram)\b', 'urad_dal'),
    (r'\b(masoor dal|red lentil)\b', 'masoor_dal'),
    (r'\b(chickpeas|chhole|kabuli chana)\b', 'chickpeas'),
    (r'\b(kala chana|black chana)\b', 'kala_chana'),
    (r'\b(rajma|kidney bean|kidney beans)\b', 'rajma'),
    (r'\b(peanut|peanuts|groundnut|moongfali)\b', 'peanuts'),

    # Specific Powders & Spices (Before generic seeds/leaves)
    (r'\b(dry red chill|dried red chill|dry red chili|red chillies)\b', 'dry_red_chili'),
    (r'\b(green chilli|green chillies|green chili|hari mirch)\b', 'green_chili'),
    (r'\b(red chilli powder|red chili powder|kashmiri mirch|lal mirch)\b', 'red_chili_powder'),
    (r'\b(coriander powder|dhania powder)\b', 'coriander_powder'),
    (r'\b(coriander leaves|dhania leaves|fresh coriander|cilantro)\b', 'coriander_leaves'),
    (r'\b(cumin powder|jeera powder)\b', 'cumin_powder'),
    (r'\b(cumin seeds|cumin seed|jeera seeds|jeera)\b', 'cumin_seeds'),
    (r'\b(mustard seeds|mustard seed|rai|sarson)\b', 'mustard_seeds'),
    (r'\b(turmeric powder|turmeric|haldi)\b', 'turmeric'),
    (r'\b(garam masala)\b', 'garam_masala'),
    (r'\b(chaat masala)\b', 'chaat_masala'),
    (r'\b(sambar powder|rasam powder|bisi bele bath powder)\b', 'sambar_powder'),
    (r'\b(amchur|aamchur|dry mango powder)\b', 'amchur'),
    (r'\b(kasuri methi|dried fenugreek)\b', 'kasuri_methi'),
    (r'\b(fresh methi|methi leaves|fenugreek leaves)\b', 'methi_leaves'),
    (r'\b(asafoetida|hing)\b', 'asafoetida'),
    (r'\b(curry leaves|kadi patta|curry leaf)\b', 'curry_leaves'),
    (r'\b(mint leaves|mint|pudina)\b', 'mint_leaves'),
    (r'\b(tamarind paste|tamarind pulp|tamarind water|tamarind|imli)\b', 'tamarind'),
    (r'\b(black pepper powder|black pepper|kali mirch|peppercorn)\b', 'black_pepper'),
    (r'\b(cardamom powder|cardamom|elaichi)\b', 'cardamom'),
    (r'\b(cloves|clove|laung)\b', 'cloves'),
    (r'\b(cinnamon stick|cinnamon|dalchini)\b', 'cinnamon'),
    (r'\b(fennel seeds|fennel|saunf)\b', 'fennel_seeds'),
    (r'\b(carom seeds|ajwain)\b', 'carom_seeds'),
    (r'\b(sesame seeds|til)\b', 'sesame_seeds'),
    (r'\b(cashew|cashews|kaju)\b', 'cashews'),
    (r'\b(almond|almonds|badam)\b', 'almonds'),
    (r'\b(raisin|raisins|kishmish)\b', 'raisins'),

    # Dairy, Milks & Plant Extracts
    (r'\b(coconut milk)\b', 'coconut_milk'),
    (r'\b(fresh coconut|grated coconut|coconut)\b', 'fresh_coconut'),
    (r'\b(curd|yogurt|dahi|buttermilk|mattha)\b', 'curd'),
    (r'\b(paneer|cottage cheese)\b', 'paneer'),
    (r'\b(tofu)\b', 'tofu'),
    (r'\b(cow milk|milk|doodh)\b', 'milk'),
    (r'\b(desi ghee|ghee)\b', 'ghee'),
    (r'\b(butter|makhan)\b', 'butter'),
    (r'\b(cheese|cheddar|mozzarella|parmesan)\b', 'cheese_cheddar'),
    (r'\b(fresh cream|cream|malai)\b', 'fresh_cream'),

    # Produce / Veggies
    (r'\b(ginger garlic paste|adrak lahsun paste)\b', 'ginger'),
    (r'\b(ginger|adrak)\b', 'ginger'),
    (r'\b(garlic|lahsun|lasun)\b', 'garlic'),
    (r'\b(spring onion|shallot|onion|pyaz)\b', 'onion'),
    (r'\b(tomato puree|tomato sauce)\b', 'tomato_sauce'),
    (r'\b(tomato|tamatar|tomatoes)\b', 'tomato'),
    (r'\b(potato|aloo|potatoes)\b', 'potato'),
    (r'\b(spinach|palak)\b', 'spinach'),
    (r'\b(cauliflower|gobi|gobhi)\b', 'cauliflower'),
    (r'\b(cabbage|patta gobi|patta gobhi)\b', 'cabbage'),
    (r'\b(capsicum|bell pepper|shimla mirch)\b', 'bell_pepper'),
    (r'\b(carrot|carrots|gajar)\b', 'carrot'),
    (r'\b(green peas|peas|matar)\b', 'green_peas'),
    (r'\b(cucumber|kheera)\b', 'cucumber'),
    (r'\b(lemon juice|lemon|lime|nimbu)\b', 'lemon'),
    (r'\b(mushroom|mushrooms)\b', 'mushroom'),
    (r'\b(avocado)\b', 'avocado'),
    (r'\b(brinjal|eggplant|baingan|aubergine)\b', 'brinjal'),
    (r'\b(bhindi|okra|lady finger)\b', 'bhindi'),
    (r'\b(karela|bitter gourd|pavakkai)\b', 'karela'),
    (r'\b(lauki|bottle gourd|doodhi|ghiya)\b', 'lauki'),
    (r'\b(ridge gourd|turai|peerkangai)\b', 'ridge_gourd'),
    (r'\b(french beans|green beans|beans)\b', 'french_beans'),
    (r'\b(drumstick|sahjan|murungakkai)\b', 'drumstick'),
    (r'\b(radish|mooli)\b', 'radish'),
    (r'\b(beetroot|chukandar)\b', 'beetroot'),
    (r'\b(pumpkin|kaddu)\b', 'pumpkin'),
    (r'\b(sweet potato|shakarkand)\b', 'sweet_potato'),
    (r'\b(raw banana|kachha kela|plantain)\b', 'raw_banana'),

    # Meats
    (r'\b(chicken breast|chicken)\b', 'chicken_breast'),
    (r'\b(egg|eggs|anda)\b', 'egg'),
    (r'\b(fish|salmon|pomfret|rohu|surmai)\b', 'fish_fillet'),
    (r'\b(mutton|lamb|goat meat)\b', 'mutton'),
    (r'\b(prawn|prawns|shrimp)\b', 'prawns'),

    # Oils & Basic Pantry
    (r'\b(oil|sunflower oil|mustard oil|sesame oil|til oil|refined oil|groundnut oil)\b', 'cooking_oil'),
    (r'\b(salt|namak)\b', 'salt'),
    (r'\b(sugar|cheeni)\b', 'sugar'),
    (r'\b(jaggery|gud|gur)\b', 'jaggery'),
    (r'\b(soy sauce)\b', 'soy_sauce'),
]

def match_ingredient_id(raw_text):
    t = raw_text.lower().strip()
    if any(ig in t for ig in ['water', 'ice', 'toothpick', 'skewer', 'bird lime', 'slaked lime', 'sprite', 'soda']):
        return None
    # Garlic cloves must match garlic, not the spice cloves (laung)
    if 'garlic' in t or 'lahsun' in t or 'lasun' in t:
        return 'garlic'
    for pattern, ing_id in lookup_rules:
        if re.search(pattern, t, re.I):
            return ing_id
    return None

def parse_qty_unit(raw_str, default_unit='g'):
    s = raw_str.strip().lower()
    if any(k in s for k in ['to taste', 'as needed', 'as required', 'pinch']):
        return (5.0 if default_unit in ['g', 'ml'] else 1.0), default_unit

    s = s.replace('1/2', '0.5').replace('1/4', '0.25').replace('3/4', '0.75').replace('1/3', '0.33').replace('2/3', '0.66')
    s = re.sub(r'(\d+(?:\.\d+)?)\s*-\s*(\d+(?:\.\d+)?)', r'\2', s)

    m = re.match(r'^([\d\.]+)\s*(kg|kilogram|g|gram|grams|gm|gms|ml|l|liter|litre|tsp|teaspoon|teaspoons|tbsp|tablespoon|tablespoons|cup|cups|inch|inches|clove|cloves|piece|pieces|sprig|sprigs)?\b', s)
    if m:
        val = float(m.group(1))
        u = m.group(2) or ''
        if u in ['kg', 'kilogram']:
            # Typos in scraped recipes (e.g. 750 kg chicken was meant to be 750 grams)
            if val > 10.0:
                return val, 'g'
            return val * 1000.0, 'g'
        elif u in ['g', 'gram', 'grams', 'gm', 'gms']:
            if default_unit == 'pc':
                # E.g. "500 grams lemons" -> ~10 lemons
                return max(1.0, round(val / 50.0)), 'pc'
            return max(1.0, val), 'g'
        elif u in ['ml']:
            return max(1.0, val), 'ml'
        elif u in ['l', 'liter', 'litre']:
            # Typos in scraped recipes (e.g. 200 liter coconut milk was meant to be 200 ml)
            if val > 10.0:
                return val, 'ml'
            return val * 1000.0, 'ml'
        elif u in ['cup', 'cups']:
            return (val * 150.0 if default_unit == 'g' else val * 200.0), default_unit
        elif u in ['tbsp', 'tablespoon', 'tablespoons']:
            return (val * 15.0 if default_unit in ['g', 'ml'] else val), default_unit
        elif u in ['tsp', 'teaspoon', 'teaspoons']:
            return (val * 5.0 if default_unit in ['g', 'ml'] else val), default_unit
        elif u in ['clove', 'cloves', 'piece', 'pieces', 'inch', 'inches', 'sprig', 'sprigs']:
            return (val * 5.0 if default_unit == 'g' else max(1.0, val)), default_unit
        else:
            if default_unit == 'pc':
                return max(1.0, val), 'pc'
            else:
                # E.g. "10 cashews" -> ~15g, not 400g!
                return max(5.0, val * 2.0), 'g'

    return (40.0 if default_unit in ['g', 'ml'] else 1.0), default_unit

def detect_appliances(text):
    apps = set(["Stovetop"])
    t = text.lower()
    if any(w in t for w in ["pressure cooker", "whistle", "cooker"]): apps.add("Pressure Cooker")
    if any(w in t for w in ["bake", "oven", "preheat", "roast"]): apps.add("Oven")
    if any(w in t for w in ["air fry", "airfryer", "air fryer"]): apps.add("Air Fryer")
    if any(w in t for w in ["microwave"]): apps.add("Microwave")
    if any(w in t for w in ["blend", "puree", "grind", "mixer", "grinder"]): apps.add("Blender")
    return list(apps)

def parse_steps_with_timers(instructions):
    # 1. Clean joined sentences e.g. 'bowl.Heat' -> 'bowl. Heat'
    t = re.sub(r'(\w)\.([A-Z0-9])', r'\1. \2', instructions)
    t = re.sub(r'\xa0', ' ', t)
    t = re.sub(r'\.and\b', '. And', t, flags=re.I)
    t = re.sub(r'\.once\b', '. Once', t, flags=re.I)
    t = re.sub(r'\.now\b', '. Now', t, flags=re.I)
    t = re.sub(r'\.next\b', '. Next', t, flags=re.I)
    t = re.sub(r'\.after\b', '. After', t, flags=re.I)

    # 2. Split by sentence terminators
    sentences = [s.strip() for s in re.split(r'(?<=[.!?])\s+|\n+|\r+', t) if len(s.strip()) > 5]
    if not sentences:
        sentences = ["Prepare all ingredients and cook according to traditional method."]

    # 3. Group sentences into 3 to 7 structured cooking steps
    steps = []
    current_chunk = []
    current_len = 0

    for s in sentences:
        current_chunk.append(s)
        current_len += len(s)
        # End a step chunk if it reached good length or contains actionable milestones
        is_milestone = any(w in s.lower() for w in ['serve', 'cook for', 'minutes', 'simmer', 'turn off the heat', 'done', 'whistle', 'let it cool'])
        if current_len >= 80 or (is_milestone and current_len >= 40):
            steps.append(' '.join(current_chunk))
            current_chunk = []
            current_len = 0

    if current_chunk:
        if steps and len(steps) >= 6:
            steps[-1] += ' ' + ' '.join(current_chunk)
        else:
            steps.append(' '.join(current_chunk))

    # Fallback to limit to maximum 8 steps for optimal UI readability
    if len(steps) > 8:
        # Merge pairs
        merged = []
        for i in range(0, len(steps), 2):
            if i + 1 < len(steps):
                merged.append(steps[i] + ' ' + steps[i+1])
            else:
                merged.append(steps[i])
        steps = merged

    parsed = []
    for idx, s in enumerate(steps, start=1):
        clean_text = s.strip()
        if not clean_text.endswith('.'):
            clean_text += '.'
        # Extract timer
        match = re.search(r'(\d+)\s*(?:to\s*\d+\s*)?(?:minute|min|m\b)', clean_text, re.I)
        timer_sec = int(match.group(1)) * 60 if match else 0
        if timer_sec > 1800: timer_sec = 1800
        parsed.append({
            "step": idx,
            "instruction": clean_text,
            "timer_sec": timer_sec
        })

    return parsed

def run_etl():
    # 1. Load existing curated non-Archana recipes
    existing_recipes = []
    seen_ids = set()
    seen_titles = set()
    if os.path.exists(CURRENT_SEED):
        with open(CURRENT_SEED, 'r', encoding='utf-8') as f:
            cur_data = json.load(f)
            for r in cur_data.get('recipes', []):
                if not r['id'].startswith('ak_'):
                    existing_recipes.append(r)
                    seen_ids.add(r['id'])
                    seen_titles.add(r['title'].lower().strip())
    print(f"Loaded {len(existing_recipes)} baseline curated recipes.")

    # 2. Ingest Archana's Kitchen
    archana_recipes = []
    skipped = 0
    if os.path.exists(ARCHANA_CSV):
        with open(ARCHANA_CSV, 'r', encoding='utf-8-sig', errors='ignore') as f:
            reader = csv.DictReader(f)
            for row in reader:
                title = (row.get('TranslatedRecipeName') or row.get('RecipeName') or '').strip()
                if not title or title.lower() in seen_titles:
                    continue

                instructions = (row.get('TranslatedInstructions') or row.get('Instructions') or '').strip()
                ing_str = (row.get('TranslatedIngredients') or row.get('Ingredients') or '').strip()
                if len(instructions) < 30 or len(ing_str) < 15:
                    continue

                prep = int(row.get('PrepTimeInMins') or 15)
                cook = int(row.get('CookTimeInMins') or 25)
                servings = int(row.get('Servings') or 2)
                if prep <= 0: prep = 10
                if prep > 90: prep = 20
                if cook <= 0: cook = 15
                if cook > 120: cook = 30
                if servings <= 0 or servings > 12: servings = 2

                course = row.get('Course', 'Lunch')
                meal_type = "Lunch"
                c_lower = course.lower()
                if any(k in c_lower for k in ["breakfast", "tiffin", "morning"]):
                    meal_type = "Breakfast"
                elif any(k in c_lower for k in ["snack", "appetizer", "starter", "side dish", "dessert"]):
                    meal_type = "Snack"
                elif any(k in c_lower for k in ["dinner"]):
                    meal_type = "Dinner"
                else:
                    meal_type = "Lunch"

                diet = row.get('Diet', 'Vegetarian').lower()
                if "non" in diet or "meat" in diet or "chicken" in diet or "fish" in diet or "mutton" in diet or "prawn" in diet:
                    diet_type = "Non-Veg"
                elif "egg" in diet:
                    diet_type = "Eggetarian"
                elif "vegan" in diet:
                    diet_type = "Vegan"
                else:
                    diet_type = "Vegetarian"

                items = [i.strip() for i in ing_str.split(',') if len(i.strip()) > 1]
                rec_ingredients = []
                has_unknown = False

                for item in items:
                    matched_id = match_ingredient_id(item)
                    if matched_id is None:
                        continue
                    if matched_id not in canonical_ingredients:
                        has_unknown = True
                        break

                    c_unit = canonical_ingredients[matched_id]['unit']
                    qty, unit = parse_qty_unit(item, default_unit=c_unit)
                    
                    if not any(ri['id'] == matched_id for ri in rec_ingredients):
                        rec_ingredients.append({
                            "id": matched_id,
                            "qty": round(qty, 1),
                            "unit": unit
                        })

                if has_unknown or len(rec_ingredients) < 3:
                    skipped += 1
                    continue

                # Sanity check: individual ingredient limit and recipe-level cost/calorie bounds
                if any(ri['qty'] > 1500.0 for ri in rec_ingredients):
                    skipped += 1
                    continue

                tot_cost = 0.0
                tot_cal = 0.0
                for ri in rec_ingredients:
                    ing = canonical_ingredients[ri['id']]
                    tot_cost += ing['price'] * ri['qty']
                    factor = (ri['qty'] * 50.0 / 100.0) if ing['unit'] == 'pc' else (ri['qty'] / 100.0)
                    tot_cal += ing['cal'] * factor

                cost_per_serv = tot_cost / servings
                cal_per_serv = tot_cal / servings
                if cost_per_serv > 250.0 or cal_per_serv > 1100.0 or cal_per_serv < 50.0:
                    skipped += 1
                    continue

                clean_slug = re.sub(r'[^a-zA-Z0-9_]', '_', title.lower())
                clean_slug = re.sub(r'_+', '_', clean_slug).strip('_')[:35]
                recipe_id = f"ak_{clean_slug}"
                if recipe_id in seen_ids:
                    recipe_id = f"{recipe_id}_{len(archana_recipes)}"
                seen_ids.add(recipe_id)
                seen_titles.add(title.lower())

                cuisine_name = row.get('Cuisine', 'Indian').strip()
                if "Indian" in cuisine_name or any(r in cuisine_name for r in ["North", "South", "Andhra", "Kerala", "Tamil", "Karnataka", "Bengali", "Maharashtrian", "Gujarati", "Goan", "Punjabi", "Rajasthani", "Kashmiri", "Assamese", "Oriya", "Bihari", "Mughlai", "Chettinad", "Udupi", "Sindhi", "Parsi", "Konkan"]):
                    cuisine_cat = "Indian"
                else:
                    cuisine_cat = "International"

                desc = f"Authentic {cuisine_name} {meal_type.lower()} prepared in {prep+cook} minutes."

                archana_recipes.append({
                    "id": recipe_id,
                    "title": title[:70],
                    "description": desc,
                    "cuisine": cuisine_cat,
                    "region": cuisine_name,
                    "meal_type": meal_type,
                    "diet_type": diet_type,
                    "base_servings": servings,
                    "prep_min": prep,
                    "cook_min": cook,
                    "appliances": detect_appliances(instructions),
                    "ingredients": rec_ingredients[:10],
                    "steps": parse_steps_with_timers(instructions)
                })

    print(f"Processed {len(archana_recipes)} high-quality recipes from Archana's Kitchen (skipped {skipped}).")

    all_recipes = existing_recipes + archana_recipes
    print(f"Total Combined Recipes: {len(all_recipes)}")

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

    output_payload = {
        "version": 6,
        "seed_version": 6,
        "ingredients": ingredients_list,
        "recipes": all_recipes
    }

    with open(TARGET_SEED, "w", encoding="utf-8") as f:
        json.dump(output_payload, f, indent=2, ensure_ascii=False)

    print(f"Master seed data generated at {TARGET_SEED} with {len(ingredients_list)} ingredients and {len(all_recipes)} recipes (version 5).")

if __name__ == "__main__":
    run_etl()
