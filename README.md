<p align="center">
  <img src="assets/logo_with_text.png" alt="Tadka Logo" width="340" />
</p>

<h3 align="center">Smart Offline Meal Planning, Constraint-Driven Grocery Management & Hands-Free Cooking</h3>

<p align="center">
  <a href="apk/tadka.apk?raw=true" download="tadka.apk">
    <img src="https://img.shields.io/badge/Download_APK-v1.0.0_(Direct)-FF5722?style=for-the-badge&logo=android&logoColor=white&labelColor=212121" alt="Download APK" height="38"/>
  </a>
</p>

<p align="center">
  <a href="#one-click-download--installation"><img src="https://img.shields.io/badge/Release-v1.0.0-00C853?style=flat-square&logo=github" alt="Release Version" /></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.13+-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.3+-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" /></a>
  <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20Windows%20%7C%20iOS%20%7C%20Web-455A64?style=flat-square" alt="Platforms" />
  <img src="https://img.shields.io/badge/Database-100%25%20Offline%20SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white" alt="SQLite" />
  <img src="https://img.shields.io/badge/State-Riverpod%202.5-1A237E?style=flat-square" alt="Riverpod" />
</p>

---

## One-Click Download & Installation

Direct production Android APK download without requiring local build toolchains:

<p align="center">
  <a href="apk/tadka.apk?raw=true" download="tadka.apk">
    <img src="https://img.shields.io/badge/Download-Tadka%20APK%20(v1.0.0)-FF5722?style=for-the-badge&logo=android&logoColor=white" alt="Download Tadka APK" height="42" />
  </a>
</p>

| Specification | Value |
|---|---|
| **Binary Path** | [`apk/tadka.apk`](apk/tadka.apk?raw=true) |
| **Version** | `1.0.0+1` |
| **File Size** | ~68.5 MB |
| **Compatibility** | Android 5.0 (API 21) through Android 14 (API 34) |
| **Target Architectures** | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| **SHA-256 Checksum** | `22F577D6371432767A60BA2BFBB9C41178A5F6F985FDAB77E7F27B156602A7E5` |

### Android Installation Instructions

1. Click the **Download APK** badge above (or navigate to [`apk/tadka.apk`](apk/tadka.apk?raw=true)).
2. Once downloaded, open the file from your device's notification tray or **Downloads** folder.
3. If prompted with *"For your security, your phone is not allowed to install unknown apps from this source"*:
   - Select **Settings**.
   - Enable **Allow from this source**.
4. Tap **Install** to complete installation.

---

## Overview

Tadka is an offline-first kitchen assistant and meal planner built with Flutter. It models household parameters (dietary preferences, family size, INR budget, available cooking appliances, time limits, and kitchen pantry stock) to construct balanced, multi-day meal plans optimized across nutrition, variety, and cost.

All features run entirely offline. Recipes, ingredient conversions, and ICMR-NIN nutritional tables are embedded in a local SQLite database with zero cloud dependencies.

---

## Features

| Feature | Description |
|---|---|
| **Constraint-Driven Planning Engine** | Evaluates household size (1 to 10+), budget in INR, diet preference, cuisine balance, and kitchen appliances to generate complete meal schedules. |
| **Flexible Plan Durations** | Select quick presets (1, 3, 7, 14 days), month-long plans (1, 2, 3 months), or a customized duration slider (1 to 30 days). |
| **Fail-Safe Heuristic Synthesis** | Multi-tier constraint relaxation guarantees a complete plan is produced even under strict budget or preparation time bounds. |
| **Unified Smart Grocery Basket** | Aggregates ingredient quantities across all planned meals, subtracts existing pantry inventory, rounds to market units, and estimates total spend. |
| **Local Price Overrides** | Customize ingredient reference prices directly in the grocery list; overrides persist locally to mirror local market rates. |
| **Rethink Plan (Directional Bias)** | Re-synthesize existing plans on the fly with targeted bias: Cheaper, High-Protein, Faster Cooking, More Indian, More Global, or Maximum Variety. |
| **Individual Meal Swapping** | Swap any breakfast, lunch, snack, or dinner with tailored candidate dishes matching the target day's nutritional profile. |
| **Hands-Free Cooking Mode** | High-contrast UI with large recipe typography, per-step countdown timers, sound alerts, and pause/resume controls. |
| **IFCT 2017 & USDA Nutrition** | Verified nutritional composition (calories, protein, carbs, fats, fiber) computed per serving from ICMR-NIN IFCT 2017 tables. |
| **100% Offline & Private** | Zero network calls, zero telemetry, zero account creation. All data remains strictly local. |

---

## Diet-Type Visual System

Tadka applies an intuitive colour-coding system across chips, badges, recipe cards, and nutritional summaries:

| Diet Type | Accent Colour | Background Chip | UI Icon Identifier | Target Dishes |
|---|---|---|---|---|
| **Vegan** | `#1B5E20` (Deep Forest) | `#E8F5E9` | `Icons.eco` | Plant-based, dairy-free |
| **Vegetarian** | `#388E3C` (Fresh Green) | `#F1F8E9` | `Icons.spa` | Lacto-vegetarian dishes |
| **Eggetarian** | `#F57F17` (Warm Amber) | `#FFF8E1` | `Icons.egg_outlined` | Egg and vegetarian options |
| **Non-Veg** | `#B71C1C` (Crimson Red) | `#FFEBEE` | `Icons.set_meal` | Poultry, seafood, and meat |
| **Mixed** | `#37474F` (Slate Grey) | `#ECEFF1` | `Icons.restaurant` | Multi-diet households |

---

## Onboarding Flow

The onboarding wizard captures household parameters through a nine-step guided sequence:

1. **Duration Presets**: Quick options (1, 3, 7, 14 days), monthly options (1, 2, 3 months), or a custom day slider.
2. **Household Size**: Number of individuals (1 to 10+); auto-scales ingredient quantities and nutritional benchmarks.
3. **Budget Target**: Total or per-day INR budget targets with real-time affordability feedback.
4. **Dietary Preference**: Vegan, Vegetarian, Eggetarian, Non-Veg, or Mixed.
5. **Cuisine Mix**: Interactive slider balancing authentic Indian recipes and global dishes.
6. **Owned Appliances**: Gas/Induction Stove, Pressure Cooker, Oven, Air Fryer, Blender/Mixer, Microwave.
7. **Cooking Time**: Quick (< 30 min), Moderate (< 60 min), or Flexible.
8. **Pantry Inventory**: Check off pantry staples already in your kitchen so they are deducted from the shopping basket.
9. **Instant Plan Synthesis**: Immediate offline generation and preview of the multi-day schedule.

---

## Architecture & Project Structure

Tadka follows a clean, feature-first architectural pattern with Riverpod state management:

```
tadka/
|-- apk/                             # Production release APK distribution
|   |-- tadka.apk                    # Android release binary (v1.0.0)
|   `-- README.md                    # Build and checksum documentation
|-- assets/                          # Static assets and seed data
|   |-- logo_with_text.png           # Branding and UI headers
|   |-- logo_without_text.png        # App icons and badges
|   `-- data/
|       `-- tadka_seed_data.json     # Compiled 6,800+ recipes and ingredient database
|-- data/raw/                        # Source datasets and ingestion manifests
|   |-- dataset_manifest.json        # Data provenance and checksum manifest
|   |-- archana_kitchen_recipes.csv  # Archana's Kitchen dataset (6,871 recipes)
|   `-- ifct_2017_nutrition.csv      # ICMR-NIN nutritional composition table
|-- lib/
|   |-- main.dart                    # Application entry point and theme initialization
|   |-- core/
|   |   |-- database/                # SQLite helper, schema creation, FFI loader
|   |   |-- models/                  # Recipe, Ingredient, MealPlan, UserConstraints, GroceryItem
|   |   |-- providers/               # Centralized Riverpod state providers
|   |   `-- theme/                   # AppTheme, diet colors, MD3 typography, palettes
|   `-- features/
|       |-- onboarding/              # 9-step constraint wizard with state persistence
|       |-- planning/                # PlanningEngine, RethinkModal, Swap and Extend sheets
|       |-- dashboard/               # Meal planner view, date tracker, day carousel
|       |-- recipes/                 # Recipe explorer, servings scaler, step previews
|       |-- grocery/                 # Aggregated shopping list, price override engine
|       |-- cooking/                 # Distraction-free Cooking Mode with step timers
|       |-- nutrition/               # NutritionEngine (macro calculation per serving)
|       `-- pricing/                 # PricingEngine (unit pricing and user overrides)
|-- scripts/                         # Python ETL pipelines and validation tools
|   |-- fetch_datasets.py            # Automated raw dataset fetcher
|   |-- etl_pipeline.py              # Recipe parsing, ingredient normalization, nutrition join
|   `-- audit_seed.py                # Data validation and schema integrity checks
`-- test/                            # Unit and integration test suites
```

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) `>= 3.13.0`
- [Dart SDK](https://dart.dev) `>= 3.3.0`
- Android SDK (for Android builds) or Visual Studio C++ (for Windows desktop builds)

### 1. Clone & Setup

```bash
git clone https://github.com/Siddhant/tadka.git
cd tadka

flutter pub get
```

### 2. Run the App

```bash
# Android device or emulator
flutter run -d android

# Windows desktop (with native SQLite FFI)
flutter run -d windows

# Chrome (Web)
flutter run -d chrome
```

### 3. Run Automated Tests

```bash
flutter test
```

### 4. Build Production Binaries

```bash
# Android APK
flutter build apk --release

# Windows Desktop executable
flutter build windows --release
```

The compiled release APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

---

## Dependencies

| Package | Purpose |
|---|---|
| [`flutter_riverpod`](https://pub.dev/packages/flutter_riverpod) | Reactive state management |
| [`sqflite`](https://pub.dev/packages/sqflite) | Local SQLite database on mobile |
| [`sqflite_common_ffi`](https://pub.dev/packages/sqflite_common_ffi) | Desktop SQLite FFI support for Windows and Linux |
| [`google_fonts`](https://pub.dev/packages/google_fonts) | Inter typography styling |
| [`flutter_svg`](https://pub.dev/packages/flutter_svg) | Vector icon and graphic rendering |
| [`intl`](https://pub.dev/packages/intl) | Currency formatting (INR) and date localization |
| [`uuid`](https://pub.dev/packages/uuid) | Unique deterministic IDs for meal plans and shopping items |
| [`path_provider`](https://pub.dev/packages/path_provider) | Cross-platform persistent filesystem storage |

---

## Privacy & Offline Architecture

- **No Network Permissions Required**: Tadka does not send analytics, telemetry, or crash reports to any external service.
- **Local Persistence**: All generated meal plans, pantry records, custom price overrides, and preferences remain on your device in local SQLite storage.
