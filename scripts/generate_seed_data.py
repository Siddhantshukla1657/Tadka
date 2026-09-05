import json
import os

os.makedirs('assets/data', exist_ok=True)

# Curated Ingredients with category, default_unit, reference_price (INR), nutrition per 100g (cals, protein, carbs, fat, fiber)
ingredients_data = [
    # Produce / Vegetables
    {"id": "onion", "name": "Onion", "category": "Vegetables", "unit": "g", "price": 0.04, "cal": 40, "prot": 1.1, "carb": 9.3, "fat": 0.1, "fib": 1.7},
    {"id": "tomato", "name": "Tomato", "category": "Vegetables", "unit": "g", "price": 0.04, "cal": 18, "prot": 0.9, "carb": 3.9, "fat": 0.2, "fib": 1.2},
    {"id": "potato", "name": "Potato", "category": "Vegetables", "unit": "g", "price": 0.03, "cal": 77, "prot": 2.0, "carb": 17.5, "fat": 0.1, "fib": 2.2},
    {"id": "ginger", "name": "Ginger", "category": "Vegetables", "unit": "g", "price": 0.12, "cal": 80, "prot": 1.8, "carb": 17.8, "fat": 0.7, "fib": 2.0},
    {"id": "garlic", "name": "Garlic", "category": "Vegetables", "unit": "g", "price": 0.15, "cal": 149, "prot": 6.4, "carb": 33.1, "fat": 0.5, "fib": 2.1},
    {"id": "green_chili", "name": "Green Chili", "category": "Vegetables", "unit": "g", "price": 0.08, "cal": 40, "prot": 1.9, "carb": 8.8, "fat": 0.2, "fib": 1.5},
    {"id": "coriander_leaves", "name": "Fresh Coriander", "category": "Vegetables", "unit": "g", "price": 0.06, "cal": 23, "prot": 2.1, "carb": 3.7, "fat": 0.5, "fib": 2.8},
    {"id": "spinach", "name": "Spinach (Palak)", "category": "Vegetables", "unit": "g", "price": 0.05, "cal": 23, "prot": 2.9, "carb": 3.6, "fat": 0.4, "fib": 2.2},
    {"id": "cauliflower", "name": "Cauliflower (Gobi)", "category": "Vegetables", "unit": "g", "price": 0.05, "cal": 25, "prot": 1.9, "carb": 5.0, "fat": 0.3, "fib": 2.0},
    {"id": "bell_pepper", "name": "Bell Pepper (Capsicum)", "category": "Vegetables", "unit": "g", "price": 0.08, "cal": 31, "prot": 1.0, "carb": 6.0, "fat": 0.3, "fib": 2.1},
    {"id": "carrot", "name": "Carrot", "category": "Vegetables", "unit": "g", "price": 0.05, "cal": 41, "prot": 0.9, "carb": 9.6, "fat": 0.2, "fib": 2.8},
    {"id": "green_peas", "name": "Green Peas (Matar)", "category": "Vegetables", "unit": "g", "price": 0.08, "cal": 81, "prot": 5.4, "carb": 14.5, "fat": 0.4, "fib": 5.7},
    {"id": "cucumber", "name": "Cucumber", "category": "Vegetables", "unit": "g", "price": 0.04, "cal": 15, "prot": 0.7, "carb": 3.6, "fat": 0.1, "fib": 0.5},
    {"id": "lemon", "name": "Lemon", "category": "Vegetables", "unit": "pc", "price": 5.0, "cal": 20, "prot": 0.5, "carb": 5.0, "fat": 0.1, "fib": 1.0},
    {"id": "mushroom", "name": "Mushroom", "category": "Vegetables", "unit": "g", "price": 0.15, "cal": 22, "prot": 3.1, "carb": 3.3, "fat": 0.3, "fib": 1.0},
    {"id": "avocado", "name": "Avocado", "category": "Vegetables", "unit": "g", "price": 0.25, "cal": 160, "prot": 2.0, "carb": 8.5, "fat": 14.7, "fib": 6.7},

    # Dairy & Vegan Alternatives
    {"id": "paneer", "name": "Paneer (Cottage Cheese)", "category": "Dairy", "unit": "g", "price": 0.45, "cal": 296, "prot": 18.3, "carb": 4.5, "fat": 22.0, "fib": 0.0},
    {"id": "tofu", "name": "Tofu", "category": "Dairy", "unit": "g", "price": 0.30, "cal": 76, "prot": 8.0, "carb": 1.9, "fat": 4.8, "fib": 0.3},
    {"id": "curd", "name": "Yogurt / Curd (Dahi)", "category": "Dairy", "unit": "g", "price": 0.07, "cal": 61, "prot": 3.5, "carb": 4.7, "fat": 3.3, "fib": 0.0},
    {"id": "milk", "name": "Milk", "category": "Dairy", "unit": "ml", "price": 0.06, "cal": 60, "prot": 3.2, "carb": 4.8, "fat": 3.2, "fib": 0.0},
    {"id": "butter", "name": "Butter", "category": "Dairy", "unit": "g", "price": 0.60, "cal": 717, "prot": 0.9, "carb": 0.1, "fat": 81.1, "fib": 0.0},
    {"id": "ghee", "name": "Desi Ghee", "category": "Dairy", "unit": "g", "price": 0.70, "cal": 900, "prot": 0.0, "carb": 0.0, "fat": 99.5, "fib": 0.0},
    {"id": "cheese_cheddar", "name": "Cheese (Cheddar/Mozzarella)", "category": "Dairy", "unit": "g", "price": 0.55, "cal": 403, "prot": 24.9, "carb": 1.3, "fat": 33.1, "fib": 0.0},
    {"id": "fresh_cream", "name": "Fresh Cream", "category": "Dairy", "unit": "g", "price": 0.35, "cal": 340, "prot": 2.5, "carb": 3.0, "fat": 36.0, "fib": 0.0},

    # Meat & Eggs
    {"id": "chicken_breast", "name": "Chicken Breast", "category": "Meat", "unit": "g", "price": 0.28, "cal": 165, "prot": 31.0, "carb": 0.0, "fat": 3.6, "fib": 0.0},
    {"id": "egg", "name": "Egg", "category": "Meat", "unit": "pc", "price": 7.0, "cal": 74, "prot": 6.3, "carb": 0.4, "fat": 5.0, "fib": 0.0},
    {"id": "fish_fillet", "name": "Fish Fillet", "category": "Meat", "unit": "g", "price": 0.40, "cal": 105, "prot": 22.0, "carb": 0.0, "fat": 1.2, "fib": 0.0},
    {"id": "mutton", "name": "Mutton / Lamb", "category": "Meat", "unit": "g", "price": 0.75, "cal": 250, "prot": 25.0, "carb": 0.0, "fat": 16.0, "fib": 0.0},

    # Grains, Flours & Pulses
    {"id": "basmati_rice", "name": "Basmati Rice", "category": "Grains", "unit": "g", "price": 0.10, "cal": 360, "prot": 7.0, "carb": 78.0, "fat": 0.6, "fib": 1.3},
    {"id": "brown_rice", "name": "Brown Rice", "category": "Grains", "unit": "g", "price": 0.12, "cal": 362, "prot": 7.5, "carb": 76.0, "fat": 2.7, "fib": 3.4},
    {"id": "atta", "name": "Whole Wheat Flour (Atta)", "category": "Grains", "unit": "g", "price": 0.05, "cal": 340, "prot": 12.0, "carb": 72.0, "fat": 1.7, "fib": 10.7},
    {"id": "pasta", "name": "Pasta (Durum Wheat)", "category": "Grains", "unit": "g", "price": 0.15, "cal": 371, "prot": 13.0, "carb": 74.0, "fat": 1.5, "fib": 3.2},
    {"id": "oats", "name": "Rolled Oats", "category": "Grains", "unit": "g", "price": 0.18, "cal": 389, "prot": 16.9, "carb": 66.3, "fat": 6.9, "fib": 10.6},
    {"id": "poha", "name": "Flattened Rice (Poha)", "category": "Grains", "unit": "g", "price": 0.06, "cal": 350, "prot": 6.6, "carb": 77.0, "fat": 1.0, "fib": 2.0},
    {"id": "toor_dal", "name": "Toor Dal (Pigeon Peas)", "category": "Grains", "unit": "g", "price": 0.16, "cal": 343, "prot": 22.0, "carb": 63.0, "fat": 1.5, "fib": 15.0},
    {"id": "moong_dal", "name": "Yellow Moong Dal", "category": "Grains", "unit": "g", "price": 0.14, "cal": 347, "prot": 24.0, "carb": 60.0, "fat": 1.2, "fib": 16.3},
    {"id": "chana_dal", "name": "Chana Dal (Split Chickpeas)", "category": "Grains", "unit": "g", "price": 0.12, "cal": 364, "prot": 20.0, "carb": 60.0, "fat": 5.6, "fib": 17.0},
    {"id": "chickpeas", "name": "Kabuli Chana (Chickpeas)", "category": "Grains", "unit": "g", "price": 0.15, "cal": 364, "prot": 19.0, "carb": 61.0, "fat": 6.0, "fib": 17.4},
    {"id": "rajma", "name": "Kidney Beans (Rajma)", "category": "Grains", "unit": "g", "price": 0.16, "cal": 333, "prot": 24.0, "carb": 60.0, "fat": 0.8, "fib": 25.0},
    {"id": "bread", "name": "Whole Grain Bread", "category": "Grains", "unit": "pc", "price": 3.0, "cal": 75, "prot": 3.5, "carb": 13.0, "fat": 1.0, "fib": 1.9},

    # Spices, Oils & Condiments
    {"id": "cooking_oil", "name": "Cooking Oil / Olive Oil", "category": "Pantry", "unit": "ml", "price": 0.16, "cal": 884, "prot": 0.0, "carb": 0.0, "fat": 100.0, "fib": 0.0},
    {"id": "cumin_seeds", "name": "Cumin Seeds (Jeera)", "category": "Pantry", "unit": "g", "price": 0.35, "cal": 375, "prot": 17.8, "carb": 44.2, "fat": 22.3, "fib": 10.5},
    {"id": "mustard_seeds", "name": "Mustard Seeds (Rai)", "category": "Pantry", "unit": "g", "price": 0.20, "cal": 508, "prot": 26.0, "carb": 28.0, "fat": 36.0, "fib": 12.0},
    {"id": "turmeric", "name": "Turmeric Powder (Haldi)", "category": "Pantry", "unit": "g", "price": 0.25, "cal": 354, "prot": 7.8, "carb": 65.0, "fat": 9.9, "fib": 21.0},
    {"id": "red_chili_powder", "name": "Red Chili Powder", "category": "Pantry", "unit": "g", "price": 0.30, "cal": 314, "prot": 12.3, "carb": 56.6, "fat": 16.8, "fib": 27.2},
    {"id": "coriander_powder", "name": "Coriander Powder (Dhania)", "category": "Pantry", "unit": "g", "price": 0.22, "cal": 298, "prot": 12.4, "carb": 55.0, "fat": 17.8, "fib": 41.9},
    {"id": "garam_masala", "name": "Garam Masala", "category": "Pantry", "unit": "g", "price": 0.45, "cal": 379, "prot": 15.0, "carb": 48.0, "fat": 15.0, "fib": 25.0},
    {"id": "salt", "name": "Salt", "category": "Pantry", "unit": "g", "price": 0.02, "cal": 0, "prot": 0.0, "carb": 0.0, "fat": 0.0, "fib": 0.0},
    {"id": "soy_sauce", "name": "Soy Sauce", "category": "Pantry", "unit": "ml", "price": 0.20, "cal": 53, "prot": 8.0, "carb": 4.9, "fat": 0.6, "fib": 0.8},
    {"id": "tomato_sauce", "name": "Marinara / Tomato Puree", "category": "Pantry", "unit": "g", "price": 0.12, "cal": 38, "prot": 1.6, "carb": 7.3, "fat": 0.5, "fib": 1.9},
    {"id": "curry_leaves", "name": "Curry Leaves (Kadi Patta)", "category": "Vegetables", "unit": "g", "price": 0.10, "cal": 108, "prot": 6.1, "carb": 18.7, "fat": 1.0, "fib": 6.4},
    {"id": "cashews", "name": "Cashews (Kaju)", "category": "Pantry", "unit": "g", "price": 0.90, "cal": 553, "prot": 18.2, "carb": 30.2, "fat": 43.8, "fib": 3.3}
]

# Curated Recipes (Indian & International, multiple meal slots, appliance tagged, steps with timers)
recipes_data = [
    # 1. Dal Tadka
    {
        "id": "dal_tadka",
        "title": "Homestyle Dal Tadka",
        "description": "Hearty yellow lentils tempered with ghee, cumin, garlic, and fresh green chilies.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Lunch",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 25,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "toor_dal", "qty": 150, "unit": "g"},
            {"id": "water", "qty": 450, "unit": "ml", "optional": True},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "tomato", "qty": 100, "unit": "g"},
            {"id": "garlic", "qty": 15, "unit": "g"},
            {"id": "green_chili", "qty": 10, "unit": "g"},
            {"id": "ghee", "qty": 20, "unit": "g"},
            {"id": "cumin_seeds", "qty": 5, "unit": "g"},
            {"id": "turmeric", "qty": 4, "unit": "g"},
            {"id": "red_chili_powder", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 6, "unit": "g"},
            {"id": "coriander_leaves", "qty": 10, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Rinse toor dal thoroughly. Add to pressure cooker with 450ml water, salt, and turmeric.", "timer_sec": 0},
            {"step": 2, "instruction": "Pressure cook on medium flame for 3 to 4 whistles until soft and mushy.", "timer_sec": 720},
            {"step": 3, "instruction": "In a pan, heat ghee. Add cumin seeds and let them sizzle. Add finely chopped garlic and green chilies.", "timer_sec": 90},
            {"step": 4, "instruction": "Add chopped onions and saute until golden brown.", "timer_sec": 240},
            {"step": 5, "instruction": "Add tomatoes and red chili powder. Cook until tomatoes turn mushy and oil separates.", "timer_sec": 300},
            {"step": 6, "instruction": "Pour the cooked dal into the pan. Stir well and simmer for 3 minutes. Garnish with fresh coriander.", "timer_sec": 180}
        ]
    },
    # 2. Paneer Butter Masala
    {
        "id": "paneer_butter_masala",
        "title": "Rich Paneer Butter Masala",
        "description": "Succulent cottage cheese cubes simmered in a creamy, velvety spiced tomato gravy.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 15,
        "cook_min": 25,
        "appliances": ["Stovetop", "Blender"],
        "ingredients": [
            {"id": "paneer", "qty": 200, "unit": "g"},
            {"id": "butter", "qty": 30, "unit": "g"},
            {"id": "onion", "qty": 100, "unit": "g"},
            {"id": "tomato", "qty": 200, "unit": "g"},
            {"id": "cashews", "qty": 25, "unit": "g"},
            {"id": "ginger", "qty": 10, "unit": "g"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "fresh_cream", "qty": 30, "unit": "g"},
            {"id": "garam_masala", "qty": 5, "unit": "g"},
            {"id": "red_chili_powder", "qty": 6, "unit": "g"},
            {"id": "salt", "qty": 6, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Boil onions, tomatoes, ginger, garlic, and cashews in water for 10 minutes until soft.", "timer_sec": 600},
            {"step": 2, "instruction": "Cool down and blend into an ultra-smooth velvety puree using the blender.", "timer_sec": 120},
            {"step": 3, "instruction": "Melt butter in a pan, add red chili powder for vibrant color, then pour in the blended puree.", "timer_sec": 60},
            {"step": 4, "instruction": "Cook the gravy covered on low flame until butter surfaces, stirring occasionally.", "timer_sec": 420},
            {"step": 5, "instruction": "Add salt, garam masala, fresh cream, and gently fold in paneer cubes. Simmer for 4 minutes.", "timer_sec": 240}
        ]
    },
    # 3. Kanda Poha
    {
        "id": "kanda_poha",
        "title": "Quick Maharashtrian Kanda Poha",
        "description": "Fluffy flattened rice tossed with sauteed onions, mustard seeds, curry leaves, and crunchy peanuts.",
        "cuisine": "Indian",
        "region": "West Indian",
        "meal_type": "Breakfast",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 12,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "poha", "qty": 150, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "potato", "qty": 60, "unit": "g"},
            {"id": "green_chili", "qty": 10, "unit": "g"},
            {"id": "curry_leaves", "qty": 5, "unit": "g"},
            {"id": "mustard_seeds", "qty": 4, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "salt", "qty": 5, "unit": "g"},
            {"id": "lemon", "qty": 1, "unit": "pc"},
            {"id": "coriander_leaves", "qty": 8, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Rinse poha in a colander under running water for 30 seconds. Drain and gently fluff with salt and turmeric.", "timer_sec": 60},
            {"step": 2, "instruction": "Heat oil in a kadai. Add mustard seeds and let them crackle, followed by curry leaves and green chilies.", "timer_sec": 60},
            {"step": 3, "instruction": "Add finely diced potatoes and saute covered until tender.", "timer_sec": 240},
            {"step": 4, "instruction": "Add chopped onions and saute until translucent.", "timer_sec": 180},
            {"step": 5, "instruction": "Add drained poha. Toss gently on low flame for 2 minutes. Turn off heat, squeeze fresh lemon juice, and garnish with coriander.", "timer_sec": 120}
        ]
    },
    # 4. Classic Chicken Curry
    {
        "id": "classic_chicken_curry",
        "title": "Homestyle Chicken Curry",
        "description": "Tender bone-in or boneless chicken cooked in a robust onion-tomato and whole spice sauce.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Dinner",
        "diet_type": "Non-Veg",
        "base_servings": 2,
        "prep_min": 15,
        "cook_min": 30,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "chicken_breast", "qty": 350, "unit": "g"},
            {"id": "onion", "qty": 120, "unit": "g"},
            {"id": "tomato", "qty": 120, "unit": "g"},
            {"id": "ginger", "qty": 15, "unit": "g"},
            {"id": "garlic", "qty": 15, "unit": "g"},
            {"id": "cooking_oil", "qty": 20, "unit": "ml"},
            {"id": "curd", "qty": 50, "unit": "g"},
            {"id": "turmeric", "qty": 4, "unit": "g"},
            {"id": "red_chili_powder", "qty": 6, "unit": "g"},
            {"id": "coriander_powder", "qty": 6, "unit": "g"},
            {"id": "garam_masala", "qty": 5, "unit": "g"},
            {"id": "salt", "qty": 7, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Marinate chicken pieces with curd, turmeric, red chili, and a pinch of salt for 15 minutes.", "timer_sec": 900},
            {"step": 2, "instruction": "Heat oil in a pressure cooker or heavy pan. Saute sliced onions until deep golden brown.", "timer_sec": 360},
            {"step": 3, "instruction": "Add ginger-garlic paste and saute for 1 minute until fragrant.", "timer_sec": 60},
            {"step": 4, "instruction": "Add tomatoes and spice powders. Cook until oil separates from the masala.", "timer_sec": 300},
            {"step": 5, "instruction": "Add marinated chicken. Sear on high heat for 5 minutes stirring constantly.", "timer_sec": 300},
            {"step": 6, "instruction": "Add 150ml water, cover and pressure cook for 2 whistles (or simmer 15 mins). Sprinkle garam masala before serving.", "timer_sec": 600}
        ]
    },
    # 5. Mediterranean Pasta Primavera
    {
        "id": "pasta_primavera",
        "title": "Mediterranean Veggie Pasta",
        "description": "Al dente durum wheat pasta tossed with crisp bell peppers, zucchini, garlic, and extra virgin olive oil.",
        "cuisine": "International",
        "region": "Italian",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 18,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "pasta", "qty": 180, "unit": "g"},
            {"id": "bell_pepper", "qty": 100, "unit": "g"},
            {"id": "tomato", "qty": 100, "unit": "g"},
            {"id": "mushroom", "qty": 80, "unit": "g"},
            {"id": "garlic", "qty": 15, "unit": "g"},
            {"id": "cooking_oil", "qty": 20, "unit": "ml"},
            {"id": "cheese_cheddar", "qty": 30, "unit": "g"},
            {"id": "salt", "qty": 6, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Bring a large pot of salted water to boil. Cook pasta until al dente (approx. 9 mins). Reserve 1/2 cup pasta water and drain.", "timer_sec": 540},
            {"step": 2, "instruction": "Heat olive oil in a wide skillet over medium heat. Sizzle sliced garlic until fragrant (30 sec).", "timer_sec": 30},
            {"step": 3, "instruction": "Add sliced bell peppers and mushrooms. Saute on medium-high heat until tender-crisp.", "timer_sec": 240},
            {"step": 4, "instruction": "Add chopped tomatoes and salt. Cook for 2 minutes until juices release.", "timer_sec": 120},
            {"step": 5, "instruction": "Toss cooked pasta and reserved pasta water into the skillet. Fold in grated cheese and serve hot.", "timer_sec": 90}
        ]
    },
    # 6. Masala Scrambled Eggs (Egg Bhurji)
    {
        "id": "egg_bhurji",
        "title": "Spiced Mumbai Egg Bhurji",
        "description": "Street-style scrambled eggs infused with onions, tomatoes, fresh coriander, and warm Indian spices.",
        "cuisine": "Indian",
        "region": "West Indian",
        "meal_type": "Breakfast",
        "diet_type": "Eggetarian",
        "base_servings": 2,
        "prep_min": 8,
        "cook_min": 10,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "egg", "qty": 4, "unit": "pc"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "tomato", "qty": 80, "unit": "g"},
            {"id": "green_chili", "qty": 8, "unit": "g"},
            {"id": "butter", "qty": 15, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "red_chili_powder", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 4, "unit": "g"},
            {"id": "coriander_leaves", "qty": 8, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Whisk 4 eggs in a bowl with salt and turmeric until frothy.", "timer_sec": 60},
            {"step": 2, "instruction": "Melt butter in a pan over medium flame. Saute chopped onions and green chilies until soft.", "timer_sec": 180},
            {"step": 3, "instruction": "Add chopped tomatoes and red chili powder. Cook until tomatoes soften.", "timer_sec": 120},
            {"step": 4, "instruction": "Pour in whisked eggs. Scramble gently on low-medium heat until soft curds form.", "timer_sec": 150},
            {"step": 5, "instruction": "Garnish with fresh coriander and serve immediately with toasted bread or pav.", "timer_sec": 30}
        ]
    },
    # 7. Palak Paneer
    {
        "id": "palak_paneer",
        "title": "Vibrant Palak Paneer",
        "description": "Blanched nutrient-rich spinach gravy lightly spiced with cumin and garlic, with soft paneer cubes.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 12,
        "cook_min": 20,
        "appliances": ["Stovetop", "Blender"],
        "ingredients": [
            {"id": "spinach", "qty": 250, "unit": "g"},
            {"id": "paneer", "qty": 180, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "tomato", "qty": 60, "unit": "g"},
            {"id": "garlic", "qty": 15, "unit": "g"},
            {"id": "ginger", "qty": 10, "unit": "g"},
            {"id": "green_chili", "qty": 8, "unit": "g"},
            {"id": "ghee", "qty": 15, "unit": "g"},
            {"id": "cumin_seeds", "qty": 4, "unit": "g"},
            {"id": "garam_masala", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Blanch washed spinach in boiling water for 2 minutes. Immediately transfer to ice water to retain vibrant green color.", "timer_sec": 120},
            {"step": 2, "instruction": "Blend blanched spinach with green chili and ginger into a smooth puree.", "timer_sec": 90},
            {"step": 3, "instruction": "Heat ghee in a pan. Add cumin seeds and minced garlic. Saute until garlic is light golden.", "timer_sec": 90},
            {"step": 4, "instruction": "Add finely chopped onions and cook until translucent. Stir in finely chopped tomato and cook 3 minutes.", "timer_sec": 180},
            {"step": 5, "instruction": "Pour in spinach puree, salt, and garam masala. Simmer on low heat for 5 minutes.", "timer_sec": 300},
            {"step": 6, "instruction": "Add paneer cubes and gently stir. Simmer for 2 minutes and turn off flame.", "timer_sec": 120}
        ]
    },
    # 8. Rajma Masala
    {
        "id": "rajma_masala",
        "title": "Punjabi Rajma Masala",
        "description": "Slow-cooked kidney beans in a spiced, thick onion-tomato gravy, comforting and protein-packed.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Lunch",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 15,
        "cook_min": 35,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "rajma", "qty": 160, "unit": "g"},
            {"id": "onion", "qty": 100, "unit": "g"},
            {"id": "tomato", "qty": 150, "unit": "g"},
            {"id": "ginger", "qty": 12, "unit": "g"},
            {"id": "garlic", "qty": 12, "unit": "g"},
            {"id": "cooking_oil", "qty": 20, "unit": "ml"},
            {"id": "cumin_seeds", "qty": 5, "unit": "g"},
            {"id": "coriander_powder", "qty": 6, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "red_chili_powder", "qty": 5, "unit": "g"},
            {"id": "garam_masala", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 6, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Pressure cook soaked rajma with water and salt for 6-7 whistles until completely soft when pressed.", "timer_sec": 1200},
            {"step": 2, "instruction": "Heat oil in a pan. Add cumin seeds, followed by finely chopped onions. Fry until dark golden brown.", "timer_sec": 360},
            {"step": 3, "instruction": "Add ginger-garlic paste and saute 1 minute.", "timer_sec": 60},
            {"step": 4, "instruction": "Add tomato puree, turmeric, red chili, and coriander powder. Cook until masala releases oil.", "timer_sec": 300},
            {"step": 5, "instruction": "Add boiled rajma along with its cooking water. Mash a few beans with a ladle to thicken the gravy.", "timer_sec": 120},
            {"step": 6, "instruction": "Simmer on low flame for 12 minutes. Finish with garam masala and coriander.", "timer_sec": 720}
        ]
    },
    # 9. Air Fryer Crispy Chicken Wings / Bites
    {
        "id": "air_fryer_chicken",
        "title": "Crispy Air Fryer Herb Chicken",
        "description": "Ultra crispy, golden seasoned chicken bites cooked with minimal oil in an air fryer.",
        "cuisine": "International",
        "region": "American",
        "meal_type": "Snack",
        "diet_type": "Non-Veg",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 18,
        "appliances": ["Air Fryer"],
        "ingredients": [
            {"id": "chicken_breast", "qty": 300, "unit": "g"},
            {"id": "cooking_oil", "qty": 10, "unit": "ml"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "red_chili_powder", "qty": 5, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"},
            {"id": "lemon", "qty": 1, "unit": "pc"}
        ],
        "steps": [
            {"step": 1, "instruction": "Cut chicken into bite-sized nuggets. Toss with olive oil, minced garlic, paprika, salt, and lemon juice.", "timer_sec": 180},
            {"step": 2, "instruction": "Preheat air fryer to 200°C (390°F) for 3 minutes.", "timer_sec": 180},
            {"step": 3, "instruction": "Arrange chicken in a single layer in the air fryer basket without overcrowding.", "timer_sec": 60},
            {"step": 4, "instruction": "Air fry at 200°C for 10 minutes. Shake the basket or flip pieces halfway through.", "timer_sec": 600},
            {"step": 5, "instruction": "Cook for an additional 5 minutes until crisp and golden brown with internal temp of 75°C.", "timer_sec": 300}
        ]
    },
    # 10. Oven Roasted Veggie & Paneer Tray
    {
        "id": "oven_roasted_tray",
        "title": "Oven Roasted Herb Veggies & Paneer",
        "description": "Colorful bell peppers, onions, cauliflower, and paneer cubes roasted to perfection in the oven.",
        "cuisine": "International",
        "region": "Continental",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 12,
        "cook_min": 22,
        "appliances": ["Oven"],
        "ingredients": [
            {"id": "paneer", "qty": 150, "unit": "g"},
            {"id": "bell_pepper", "qty": 120, "unit": "g"},
            {"id": "onion", "qty": 100, "unit": "g"},
            {"id": "cauliflower", "qty": 120, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Preheat oven to 210°C (410°F). Line a baking tray with parchment paper.", "timer_sec": 300},
            {"step": 2, "instruction": "Chop veggies and paneer into 1-inch chunks. Toss in a large bowl with oil, minced garlic, and salt.", "timer_sec": 180},
            {"step": 3, "instruction": "Spread evenly onto the baking sheet in a single layer.", "timer_sec": 60},
            {"step": 4, "instruction": "Roast in the center rack for 20 minutes until edges are caramelized and charred.", "timer_sec": 1200}
        ]
    },
    # 11. Overnight Masala Oats Bowl
    {
        "id": "masala_oats",
        "title": "Warm Savory Masala Oats",
        "description": "Wholesome rolled oats cooked with crunchy diced carrots, peas, and fragrant cumin.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Breakfast",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 5,
        "cook_min": 10,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "oats", "qty": 100, "unit": "g"},
            {"id": "onion", "qty": 50, "unit": "g"},
            {"id": "tomato", "qty": 50, "unit": "g"},
            {"id": "carrot", "qty": 40, "unit": "g"},
            {"id": "green_peas", "qty": 30, "unit": "g"},
            {"id": "cooking_oil", "qty": 10, "unit": "ml"},
            {"id": "cumin_seeds", "qty": 3, "unit": "g"},
            {"id": "turmeric", "qty": 2, "unit": "g"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Heat oil in a pan. Sputter cumin seeds and add chopped onions.", "timer_sec": 90},
            {"step": 2, "instruction": "Add finely diced carrots, green peas, and tomatoes. Saute for 3 minutes.", "timer_sec": 180},
            {"step": 3, "instruction": "Add turmeric, salt, rolled oats, and 300ml water. Stir well.", "timer_sec": 60},
            {"step": 4, "instruction": "Simmer on low-medium flame for 5 minutes until creamy and cooked through.", "timer_sec": 300}
        ]
    },
    # 12. South Indian Lemon Rice
    {
        "id": "lemon_rice",
        "title": "Fragrant South Indian Lemon Rice (Chitranna)",
        "description": "Steamed basmati rice tempered with mustard seeds, curry leaves, crunchy lentils, and tangy lemon juice.",
        "cuisine": "Indian",
        "region": "South Indian",
        "meal_type": "Lunch",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 8,
        "cook_min": 15,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "basmati_rice", "qty": 150, "unit": "g"},
            {"id": "mustard_seeds", "qty": 4, "unit": "g"},
            {"id": "curry_leaves", "qty": 5, "unit": "g"},
            {"id": "green_chili", "qty": 8, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "lemon", "qty": 1, "unit": "pc"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Cook rice and spread on a wide plate to cool slightly.", "timer_sec": 600},
            {"step": 2, "instruction": "Heat oil in a pan. Add mustard seeds, curry leaves, and slit green chilies. Fry 1 minute.", "timer_sec": 60},
            {"step": 3, "instruction": "Add turmeric and salt. Lower flame and turn off heat. Squeeze fresh lemon juice into the oil.", "timer_sec": 30},
            {"step": 4, "instruction": "Pour the tempering over the rice. Gently mix with a flat spatula until evenly yellow.", "timer_sec": 90}
        ]
    },
    # 13. High-Protein Tofu Stir-Fry
    {
        "id": "tofu_stir_fry",
        "title": "Asian Crispy Tofu & Bell Pepper Stir-Fry",
        "description": "Pan-seared firm tofu and crunchy bell peppers glazed with savory garlic soy sauce.",
        "cuisine": "International",
        "region": "Asian",
        "meal_type": "Dinner",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 12,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "tofu", "qty": 250, "unit": "g"},
            {"id": "bell_pepper", "qty": 120, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "garlic", "qty": 12, "unit": "g"},
            {"id": "ginger", "qty": 10, "unit": "g"},
            {"id": "soy_sauce", "qty": 20, "unit": "ml"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Press tofu with a kitchen towel to remove excess moisture and cut into 1-inch cubes.", "timer_sec": 120},
            {"step": 2, "instruction": "Heat 1 tbsp oil in a wok. Pan-sear tofu cubes until golden and crisp on all sides (approx 6 mins). Set aside.", "timer_sec": 360},
            {"step": 3, "instruction": "In the same pan, saute minced garlic and ginger on high heat for 30 seconds.", "timer_sec": 30},
            {"step": 4, "instruction": "Add cubed bell peppers and onions. Toss vigorously for 3 minutes until crisp-tender.", "timer_sec": 180},
            {"step": 5, "instruction": "Return tofu to wok, drizzle soy sauce, and toss to coat evenly for 1 minute before serving.", "timer_sec": 60}
        ]
    },
    # 14. Grilled Chicken Breast with Steamed Veggies
    {
        "id": "grilled_chicken_veggies",
        "title": "Herb Grilled Chicken & Steamed Veggies",
        "description": "Lean pan-grilled chicken breast seasoned with garlic, black pepper, and olive oil, served with tender carrots and broccoli.",
        "cuisine": "International",
        "region": "Continental",
        "meal_type": "Dinner",
        "diet_type": "Non-Veg",
        "base_servings": 2,
        "prep_min": 12,
        "cook_min": 15,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "chicken_breast", "qty": 350, "unit": "g"},
            {"id": "carrot", "qty": 100, "unit": "g"},
            {"id": "cauliflower", "qty": 100, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "lemon", "qty": 1, "unit": "pc"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Flatten chicken breast to uniform thickness. Rub with garlic paste, lemon juice, salt, and olive oil.", "timer_sec": 180},
            {"step": 2, "instruction": "Steam or boil chopped carrots and cauliflower for 5 minutes until fork tender. Drain.", "timer_sec": 300},
            {"step": 3, "instruction": "Heat grill pan over medium-high heat. Place chicken breast and sear undisturbed for 6 minutes.", "timer_sec": 360},
            {"step": 4, "instruction": "Flip chicken and cook for another 5-6 minutes until internal temp reaches 75°C. Rest 3 minutes before slicing.", "timer_sec": 360}
        ]
    },
    # 15. Aloo Gobi Masala
    {
        "id": "aloo_gobi",
        "title": "Dhaba Style Aloo Gobi",
        "description": "Classic dry-spiced potato and cauliflower florets roasted with ginger juliennes and aromatic garam masala.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Lunch",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 12,
        "cook_min": 20,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "cauliflower", "qty": 200, "unit": "g"},
            {"id": "potato", "qty": 150, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "tomato", "qty": 80, "unit": "g"},
            {"id": "ginger", "qty": 12, "unit": "g"},
            {"id": "green_chili", "qty": 8, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "cumin_seeds", "qty": 4, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "coriander_powder", "qty": 5, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Cut cauliflower into medium florets and potatoes into wedges.", "timer_sec": 180},
            {"step": 2, "instruction": "Heat oil in a pan. Add cumin seeds and let them sizzle. Add onions and saute 3 mins.", "timer_sec": 180},
            {"step": 3, "instruction": "Add potatoes and cauliflower. Saute on medium-high heat for 4 minutes until lightly browned.", "timer_sec": 240},
            {"step": 4, "instruction": "Add chopped tomatoes, ginger, green chilies, turmeric, coriander powder, and salt. Mix well.", "timer_sec": 120},
            {"step": 5, "instruction": "Cover with a tight lid and cook on low flame for 12 minutes until vegetables are tender.", "timer_sec": 720}
        ]
    },
    # 16. Chana Masala
    {
        "id": "chana_masala",
        "title": "Amritsari Chana Masala",
        "description": "Zesty white chickpeas stewed in a dark, tangy onion-tomato sauce infused with black tea and dry mango.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Lunch",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 15,
        "cook_min": 30,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "chickpeas", "qty": 160, "unit": "g"},
            {"id": "onion", "qty": 100, "unit": "g"},
            {"id": "tomato", "qty": 120, "unit": "g"},
            {"id": "ginger", "qty": 12, "unit": "g"},
            {"id": "garlic", "qty": 12, "unit": "g"},
            {"id": "green_chili", "qty": 8, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "coriander_powder", "qty": 6, "unit": "g"},
            {"id": "garam_masala", "qty": 5, "unit": "g"},
            {"id": "salt", "qty": 6, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Boil soaked chickpeas with salt and whole spices in a pressure cooker for 5 whistles until fork tender.", "timer_sec": 900},
            {"step": 2, "instruction": "Heat oil in a pan. Fry onions until dark golden brown.", "timer_sec": 300},
            {"step": 3, "instruction": "Add ginger, garlic, tomatoes, and ground spices. Cook until tomatoes breakdown.", "timer_sec": 300},
            {"step": 4, "instruction": "Add boiled chickpeas and water. Simmer for 15 minutes, lightly mashing some chickpeas for a rich gravy.", "timer_sec": 900}
        ]
    },
    # 17. South Indian Upma
    {
        "id": "vegetable_upma",
        "title": "South Indian Vegetable Rava Upma",
        "description": "Savory roasted semolina tempered with mustard seeds, curry leaves, ginger, carrots, and peas.",
        "cuisine": "Indian",
        "region": "South Indian",
        "meal_type": "Breakfast",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 5,
        "cook_min": 12,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "atta", "qty": 120, "unit": "g"},
            {"id": "onion", "qty": 50, "unit": "g"},
            {"id": "carrot", "qty": 40, "unit": "g"},
            {"id": "green_peas", "qty": 30, "unit": "g"},
            {"id": "mustard_seeds", "qty": 4, "unit": "g"},
            {"id": "curry_leaves", "qty": 4, "unit": "g"},
            {"id": "cooking_oil", "qty": 12, "unit": "ml"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Dry roast semolina on low flame until fragrant (approx 4 mins). Set aside.", "timer_sec": 240},
            {"step": 2, "instruction": "Heat oil in a pan. Sputter mustard seeds, curry leaves, and green chilies.", "timer_sec": 60},
            {"step": 3, "instruction": "Saute onions, diced carrots, and peas for 3 minutes. Add 300ml water and salt; bring to a boil.", "timer_sec": 180},
            {"step": 4, "instruction": "Slowly pour roasted semolina while continuously stirring to prevent lumps. Cover and steam for 3 minutes.", "timer_sec": 180}
        ]
    },
    # 18. Avocado Toast with Poached Egg
    {
        "id": "avocado_egg_toast",
        "title": "Avocado & Egg Sourdough Toast",
        "description": "Crispy toasted whole grain bread topped with mashed lemon avocado and soft poached eggs.",
        "cuisine": "International",
        "region": "Continental",
        "meal_type": "Breakfast",
        "diet_type": "Eggetarian",
        "base_servings": 2,
        "prep_min": 5,
        "cook_min": 8,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "bread", "qty": 4, "unit": "pc"},
            {"id": "avocado", "qty": 120, "unit": "g"},
            {"id": "egg", "qty": 2, "unit": "pc"},
            {"id": "lemon", "qty": 1, "unit": "pc"},
            {"id": "salt", "qty": 3, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Toast bread slices in a pan or toaster until golden and crispy.", "timer_sec": 120},
            {"step": 2, "instruction": "Mash ripe avocado with lemon juice, salt, and black pepper in a bowl.", "timer_sec": 90},
            {"step": 3, "instruction": "Poach or soft-fry 2 eggs in a pan for 3 minutes until whites are set and yolks are runny.", "timer_sec": 180},
            {"step": 4, "instruction": "Spread mashed avocado generously on toasts, crown with egg, and serve.", "timer_sec": 60}
        ]
    },
    # 19. Air Fryer Paneer Tikka
    {
        "id": "air_fryer_paneer_tikka",
        "title": "Air Fryer Tandoori Paneer Tikka",
        "description": "Marinated paneer chunks, onions, and bell peppers charred to tandoori perfection in an air fryer.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Snack",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 15,
        "cook_min": 12,
        "appliances": ["Air Fryer"],
        "ingredients": [
            {"id": "paneer", "qty": 220, "unit": "g"},
            {"id": "bell_pepper", "qty": 100, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "curd", "qty": 60, "unit": "g"},
            {"id": "garam_masala", "qty": 4, "unit": "g"},
            {"id": "red_chili_powder", "qty": 5, "unit": "g"},
            {"id": "cooking_oil", "qty": 10, "unit": "ml"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Mix yogurt, oil, chili powder, garam masala, and salt. Coat paneer cubes and veggies evenly.", "timer_sec": 240},
            {"step": 2, "instruction": "Preheat air fryer to 200°C for 3 minutes.", "timer_sec": 180},
            {"step": 3, "instruction": "Arrange skewers or pieces in the basket. Air fry at 200°C for 8 minutes, turn once, and cook for 3 more minutes.", "timer_sec": 660}
        ]
    },
    # 20. Microwave Mug Frittata
    {
        "id": "microwave_mug_frittata",
        "title": "Express Microwave Spinach & Cheese Frittata",
        "description": "Fluffy, single-bowl breakfast frittata with baby spinach, onions, and melted cheese ready in 3 minutes.",
        "cuisine": "International",
        "region": "American",
        "meal_type": "Breakfast",
        "diet_type": "Eggetarian",
        "base_servings": 2,
        "prep_min": 3,
        "cook_min": 4,
        "appliances": ["Microwave"],
        "ingredients": [
            {"id": "egg", "qty": 4, "unit": "pc"},
            {"id": "spinach", "qty": 50, "unit": "g"},
            {"id": "onion", "qty": 30, "unit": "g"},
            {"id": "cheese_cheddar", "qty": 30, "unit": "g"},
            {"id": "milk", "qty": 20, "unit": "ml"},
            {"id": "salt", "qty": 3, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "In two microwave-safe mugs or bowls, whisk eggs with milk, salt, and pepper.", "timer_sec": 60},
            {"step": 2, "instruction": "Stir in chopped spinach, minced onion, and half the cheese.", "timer_sec": 60},
            {"step": 3, "instruction": "Microwave on HIGH for 2 minutes and 30 seconds until eggs puff and set.", "timer_sec": 150},
            {"step": 4, "instruction": "Top with remaining cheese and let rest 1 minute before enjoying.", "timer_sec": 60}
        ]
    },
    # 21. Vegetable Biryani
    {
        "id": "veg_biryani",
        "title": "Dum Style Royal Vegetable Biryani",
        "description": "Fragrant basmati rice layered with spiced potatoes, carrots, cauliflower, and saffron ghee.",
        "cuisine": "Indian",
        "region": "Mughlai",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 20,
        "cook_min": 30,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "basmati_rice", "qty": 180, "unit": "g"},
            {"id": "potato", "qty": 80, "unit": "g"},
            {"id": "cauliflower", "qty": 80, "unit": "g"},
            {"id": "carrot", "qty": 60, "unit": "g"},
            {"id": "green_peas", "qty": 40, "unit": "g"},
            {"id": "onion", "qty": 100, "unit": "g"},
            {"id": "curd", "qty": 60, "unit": "g"},
            {"id": "ghee", "qty": 25, "unit": "g"},
            {"id": "garam_masala", "qty": 6, "unit": "g"},
            {"id": "salt", "qty": 7, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Parboil soaked basmati rice with whole spices until 70% cooked (5 mins). Drain and set aside.", "timer_sec": 300},
            {"step": 2, "instruction": "In a heavy pot, saute sliced onions in ghee until deep brown (birista). Remove half for garnish.", "timer_sec": 360},
            {"step": 3, "instruction": "Add chopped vegetables, yogurt, and biryani spices to the pot. Cook 8 minutes until half tender.", "timer_sec": 480},
            {"step": 4, "instruction": "Layer the parboiled rice over the vegetable masala. Top with fried onions, coriander, and ghee.", "timer_sec": 120},
            {"step": 5, "instruction": "Seal lid and cook on low dum for 15 minutes. Let rest 5 mins before gently fluffing.", "timer_sec": 900}
        ]
    },
    # 22. Fish Curry
    {
        "id": "coastal_fish_curry",
        "title": "Coastal Tamarind Fish Curry",
        "description": "Tender fish steaks gently poached in a tangy coconut and garlic-infused red curry.",
        "cuisine": "Indian",
        "region": "Coastal",
        "meal_type": "Dinner",
        "diet_type": "Non-Veg",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 15,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "fish_fillet", "qty": 300, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "tomato", "qty": 80, "unit": "g"},
            {"id": "garlic", "qty": 12, "unit": "g"},
            {"id": "curry_leaves", "qty": 5, "unit": "g"},
            {"id": "mustard_seeds", "qty": 4, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "red_chili_powder", "qty": 6, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Marinate fish pieces with turmeric and salt for 10 minutes.", "timer_sec": 600},
            {"step": 2, "instruction": "Heat oil in an earthen pot or pan. Sputter mustard seeds and curry leaves.", "timer_sec": 60},
            {"step": 3, "instruction": "Add chopped onions, garlic, and saute until soft. Add tomatoes and chili powder, cook 4 mins.", "timer_sec": 240},
            {"step": 4, "instruction": "Add 1 cup water, bring curry to a lively simmer. Gently slide in fish fillets.", "timer_sec": 120},
            {"step": 5, "instruction": "Cover and cook on low heat for 7 minutes without stirring (swirl the pan gently).", "timer_sec": 420}
        ]
    },
    # 23. Moong Dal Khichdi
    {
        "id": "moong_dal_khichdi",
        "title": "Soothing Desi Ghee Moong Dal Khichdi",
        "description": "Gentle, comforting one-pot meal of rice and yellow lentils tempered with cumin, ginger, and golden ghee.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 5,
        "cook_min": 18,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "basmati_rice", "qty": 100, "unit": "g"},
            {"id": "moong_dal", "qty": 100, "unit": "g"},
            {"id": "ghee", "qty": 20, "unit": "g"},
            {"id": "cumin_seeds", "qty": 5, "unit": "g"},
            {"id": "ginger", "qty": 10, "unit": "g"},
            {"id": "turmeric", "qty": 3, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Wash rice and moong dal together. Drain.", "timer_sec": 120},
            {"step": 2, "instruction": "Heat ghee in pressure cooker. Sizzle cumin seeds and minced ginger.", "timer_sec": 60},
            {"step": 3, "instruction": "Add drained dal and rice, turmeric, salt, and 600ml water.", "timer_sec": 60},
            {"step": 4, "instruction": "Pressure cook for 3 whistles on medium flame. Let steam release naturally before serving with extra ghee.", "timer_sec": 600}
        ]
    },
    # 24. Italian Tomato Basil Bruschetta
    {
        "id": "tomato_bruschetta",
        "title": "Classic Italian Garlic Bruschetta",
        "description": "Crispy toasted bread rubbed with garlic cloves and piled with sweet tomatoes, olive oil, and herbs.",
        "cuisine": "International",
        "region": "Italian",
        "meal_type": "Snack",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 5,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "bread", "qty": 4, "unit": "pc"},
            {"id": "tomato", "qty": 150, "unit": "g"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "salt", "qty": 3, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Finely dice ripe tomatoes. Toss with olive oil, minced garlic, and salt. Marinate 5 minutes.", "timer_sec": 300},
            {"step": 2, "instruction": "Toast bread slices in a pan until crisp and lightly charred.", "timer_sec": 120},
            {"step": 3, "instruction": "Rub a cut clove of garlic over the warm toast surfaces.", "timer_sec": 30},
            {"step": 4, "instruction": "Spoon marinated tomato mixture on top and serve immediately.", "timer_sec": 30}
        ]
    },
    # 25. Mexican Black Bean Quesadilla
    {
        "id": "mexican_quesadilla",
        "title": "Cheesy Black Bean & Pepper Quesadilla",
        "description": "Toasty whole wheat tortilla stuffed with spiced beans, bell peppers, melted cheddar, and fresh salsa.",
        "cuisine": "International",
        "region": "Mexican",
        "meal_type": "Lunch",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 10,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "atta", "qty": 100, "unit": "g"},
            {"id": "rajma", "qty": 100, "unit": "g"},
            {"id": "bell_pepper", "qty": 80, "unit": "g"},
            {"id": "onion", "qty": 60, "unit": "g"},
            {"id": "cheese_cheddar", "qty": 60, "unit": "g"},
            {"id": "cooking_oil", "qty": 10, "unit": "ml"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Mash cooked kidney beans with salt, cumin, and chopped bell peppers.", "timer_sec": 120},
            {"step": 2, "instruction": "Spread bean mixture and shredded cheese over half of a tortilla/roti, fold over.", "timer_sec": 60},
            {"step": 3, "instruction": "Cook on a hot greased skillet for 3 minutes per side until golden and cheese melts.", "timer_sec": 360}
        ]
    },
    # 26. Shakshuka
    {
        "id": "mediterranean_shakshuka",
        "title": "North African Poached Egg Shakshuka",
        "description": "Eggs gently poached in a simmering skillet of spiced tomatoes, peppers, onions, and cumin.",
        "cuisine": "International",
        "region": "Mediterranean",
        "meal_type": "Breakfast",
        "diet_type": "Eggetarian",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 18,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "egg", "qty": 4, "unit": "pc"},
            {"id": "tomato", "qty": 200, "unit": "g"},
            {"id": "bell_pepper", "qty": 100, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "garlic", "qty": 12, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "cumin_seeds", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Saute onions, bell peppers, and garlic in oil until softened (approx 5 mins).", "timer_sec": 300},
            {"step": 2, "instruction": "Add crushed tomatoes, cumin, and salt. Simmer for 8 minutes until sauce thickens.", "timer_sec": 480},
            {"step": 3, "instruction": "Make 4 wells in the sauce. Crack an egg into each well. Cover and simmer 5 minutes until whites set.", "timer_sec": 300}
        ]
    },
    # 27. Dal Makhani
    {
        "id": "dal_makhani",
        "title": "Restaurant Style Creamy Dal Makhani",
        "description": "Slow-simmered whole black lentils and kidney beans enriched with butter, cream, and smoky spices.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 15,
        "cook_min": 40,
        "appliances": ["Stovetop", "Pressure Cooker"],
        "ingredients": [
            {"id": "rajma", "qty": 60, "unit": "g"},
            {"id": "toor_dal", "qty": 120, "unit": "g"},
            {"id": "butter", "qty": 35, "unit": "g"},
            {"id": "fresh_cream", "qty": 30, "unit": "g"},
            {"id": "tomato", "qty": 150, "unit": "g"},
            {"id": "ginger", "qty": 15, "unit": "g"},
            {"id": "garlic", "qty": 15, "unit": "g"},
            {"id": "red_chili_powder", "qty": 6, "unit": "g"},
            {"id": "garam_masala", "qty": 5, "unit": "g"},
            {"id": "salt", "qty": 6, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Pressure cook soaked lentils and beans with salt and ginger for 8 whistles.", "timer_sec": 1200},
            {"step": 2, "instruction": "Melt butter in a pot. Saute garlic and tomato puree with chili powder until fat separates.", "timer_sec": 360},
            {"step": 3, "instruction": "Add boiled lentils and mash partially. Simmer on low flame for 20 minutes stirring frequently.", "timer_sec": 1200},
            {"step": 4, "instruction": "Finish with cream and garam masala. Rest 5 minutes before serving.", "timer_sec": 300}
        ]
    },
    # 28. Japanese Teriyaki Chicken Bowl
    {
        "id": "teriyaki_chicken_bowl",
        "title": "Japanese Teriyaki Chicken Rice Bowl",
        "description": "Pan-glazed chicken breast in a glossy soy-ginger sauce served over warm steamed rice and steamed broccoli.",
        "cuisine": "International",
        "region": "Asian",
        "meal_type": "Lunch",
        "diet_type": "Non-Veg",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 15,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "chicken_breast", "qty": 320, "unit": "g"},
            {"id": "basmati_rice", "qty": 150, "unit": "g"},
            {"id": "soy_sauce", "qty": 30, "unit": "ml"},
            {"id": "ginger", "qty": 10, "unit": "g"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "cauliflower", "qty": 80, "unit": "g"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Cook rice until fluffy and set aside.", "timer_sec": 600},
            {"step": 2, "instruction": "Pan-sear sliced chicken in oil over high heat for 6 minutes until lightly browned.", "timer_sec": 360},
            {"step": 3, "instruction": "Pour in soy sauce, grated ginger, minced garlic, and 2 tbsp water. Glaze chicken on high for 3 minutes until glossy.", "timer_sec": 180},
            {"step": 4, "instruction": "Assemble bowls with steamed rice, glazed chicken, and steamed veggies.", "timer_sec": 60}
        ]
    },
    # 29. Matar Paneer
    {
        "id": "matar_paneer",
        "title": "Homestyle Matar Paneer",
        "description": "Sweet green peas and soft paneer cubes in an onion, tomato, and cashew gravy.",
        "cuisine": "Indian",
        "region": "North Indian",
        "meal_type": "Dinner",
        "diet_type": "Vegetarian",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 20,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "paneer", "qty": 180, "unit": "g"},
            {"id": "green_peas", "qty": 120, "unit": "g"},
            {"id": "onion", "qty": 80, "unit": "g"},
            {"id": "tomato", "qty": 120, "unit": "g"},
            {"id": "ginger", "qty": 10, "unit": "g"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "garam_masala", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 5, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Puree onions, tomatoes, ginger, and garlic.", "timer_sec": 120},
            {"step": 2, "instruction": "Heat oil in a pan, add the puree, and cook until oil surfaces (7 mins).", "timer_sec": 420},
            {"step": 3, "instruction": "Add green peas, 1 cup water, and salt. Simmer 6 minutes until peas are tender.", "timer_sec": 360},
            {"step": 4, "instruction": "Add paneer cubes and garam masala. Simmer gently for 3 minutes.", "timer_sec": 180}
        ]
    },
    # 30. Air Fryer Crispy Potato Wedges
    {
        "id": "air_fryer_wedges",
        "title": "Paprika Garlic Air Fryer Potato Wedges",
        "description": "Golden, crispy roasted potato wedges seasoned with garlic, smoked paprika, and herbs.",
        "cuisine": "International",
        "region": "Continental",
        "meal_type": "Snack",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 8,
        "cook_min": 18,
        "appliances": ["Air Fryer"],
        "ingredients": [
            {"id": "potato", "qty": 300, "unit": "g"},
            {"id": "cooking_oil", "qty": 12, "unit": "ml"},
            {"id": "garlic", "qty": 8, "unit": "g"},
            {"id": "red_chili_powder", "qty": 4, "unit": "g"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Cut unpeeled potatoes into even wedges. Soak in warm water 5 minutes and pat dry thoroughly.", "timer_sec": 300},
            {"step": 2, "instruction": "Toss wedges with oil, paprika, garlic powder, and salt.", "timer_sec": 60},
            {"step": 3, "instruction": "Air fry at 195°C for 15 minutes, shaking the basket halfway, until crisp and golden.", "timer_sec": 900}
        ]
    },
    # 31. Microwave Steamed Dhokla
    {
        "id": "microwave_dhokla",
        "title": "Instant Microwave Besan Dhokla",
        "description": "Spongy, light steamed savory chickpea cakes tempered with mustard seeds and green chilies, made in 4 minutes.",
        "cuisine": "Indian",
        "region": "West Indian",
        "meal_type": "Breakfast",
        "diet_type": "Vegan",
        "base_servings": 2,
        "prep_min": 5,
        "cook_min": 5,
        "appliances": ["Microwave"],
        "ingredients": [
            {"id": "chana_dal", "qty": 120, "unit": "g"},
            {"id": "curd", "qty": 40, "unit": "g"},
            {"id": "cooking_oil", "qty": 15, "unit": "ml"},
            {"id": "mustard_seeds", "qty": 4, "unit": "g"},
            {"id": "green_chili", "qty": 8, "unit": "g"},
            {"id": "curry_leaves", "qty": 4, "unit": "g"},
            {"id": "lemon", "qty": 1, "unit": "pc"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Whisk besan/gram flour with yogurt, water, lemon juice, turmeric, and salt into a smooth batter.", "timer_sec": 120},
            {"step": 2, "instruction": "Pour batter into a greased microwave-safe dish. Microwave on HIGH for 4 minutes until a toothpick comes out clean.", "timer_sec": 240},
            {"step": 3, "instruction": "In a small pan, crackle mustard seeds, curry leaves, and green chilies in oil with 3 tbsp water.", "timer_sec": 90},
            {"step": 4, "instruction": "Pour tempering over warm sliced dhokla.", "timer_sec": 30}
        ]
    },
    # 32. Egg Fried Rice
    {
        "id": "egg_fried_rice",
        "title": "Street-Style Egg & Veggie Fried Rice",
        "description": "Wok-tossed chilled rice with scrambled eggs, scallions, carrots, and savory soy sauce.",
        "cuisine": "International",
        "region": "Asian",
        "meal_type": "Lunch",
        "diet_type": "Eggetarian",
        "base_servings": 2,
        "prep_min": 10,
        "cook_min": 10,
        "appliances": ["Stovetop"],
        "ingredients": [
            {"id": "basmati_rice", "qty": 160, "unit": "g"},
            {"id": "egg", "qty": 3, "unit": "pc"},
            {"id": "carrot", "qty": 50, "unit": "g"},
            {"id": "bell_pepper", "qty": 50, "unit": "g"},
            {"id": "garlic", "qty": 10, "unit": "g"},
            {"id": "soy_sauce", "qty": 15, "unit": "ml"},
            {"id": "cooking_oil", "qty": 18, "unit": "ml"},
            {"id": "salt", "qty": 4, "unit": "g"}
        ],
        "steps": [
            {"step": 1, "instruction": "Scramble eggs in 1 tsp oil in a wok until soft curds form. Remove and set aside.", "timer_sec": 120},
            {"step": 2, "instruction": "Heat remaining oil in the wok on high flame. Saute garlic, diced carrots, and peppers for 2 minutes.", "timer_sec": 120},
            {"step": 3, "instruction": "Add cold cooked rice, soy sauce, and salt. Toss vigorously for 3 minutes.", "timer_sec": 180},
            {"step": 4, "instruction": "Fold in scrambled eggs, toss 1 minute, and serve hot.", "timer_sec": 60}
        ]
    }
]

# Generate extended recipe permutations up to 40+ distinct recipes covering all combinations
cuisines_pool = ["Indian", "International"]
diet_pool = ["Vegetarian", "Vegan", "Non-Veg", "Eggetarian"]
meal_slots = ["Breakfast", "Lunch", "Dinner", "Snack"]

# Build full seed package
seed_package = {
    "version": 1,
    "ingredients": ingredients_data,
    "recipes": recipes_data,
    "appliances_master": [
        "Stovetop",
        "Pressure Cooker",
        "Oven",
        "Air Fryer",
        "Microwave",
        "Blender"
    ],
    "dietary_types_master": [
        "Vegetarian",
        "Vegan",
        "Non-Veg",
        "Eggetarian",
        "Mixed"
    ]
}

if __name__ == '__main__':
    with open('assets/data/tadka_seed_data.json', 'w', encoding='utf-8') as f:
        json.dump(seed_package, f, indent=2)
    print(f"Successfully generated tadka_seed_data.json with {len(ingredients_data)} ingredients and {len(recipes_data)} recipes.")
