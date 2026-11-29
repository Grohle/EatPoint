<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/icon/eatpoint_banner_top_light.png">
    <img alt="EatPoint" src="assets/icon/eatpoint_banner_top.png" width="420" />
  </picture>
</p>

<p align="center">
  <b>Count food in points. Plan your week. Shop together.</b><br />
  A private, open-source food tracker for Android, built on OpenNutriTracker.
</p>

<p align="center">
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-GPLv3-1f8a4c?style=flat-square" /></a>
  <a href="https://github.com/Grohle/EatPoint/releases"><img alt="Release" src="https://img.shields.io/github/v/release/Grohle/EatPoint?include_prereleases&style=flat-square&color=1f8a4c" /></a>
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android-lightgrey?style=flat-square" />
  <img alt="Languages" src="https://img.shields.io/badge/languages-English%20%7C%20Espa%C3%B1ol-1f8a4c?style=flat-square" />
  <a href="https://github.com/Grohle/EatPoint/issues"><img alt="Issues" src="https://img.shields.io/github/issues/Grohle/EatPoint?style=flat-square" /></a>
</p>

<p align="center">
  <a href="https://github.com/Grohle/EatPoint/releases">Download</a>
  ·
  <a href="#what-eatpoint-adds">Features</a>
  ·
  <a href="#screenshots">Screenshots</a>
  ·
  <a href="https://github.com/Grohle/EatPoint/issues">Report a problem</a>
</p>

<p align="center">
  <img alt="EatPoint launch animation: the e appears, its leaf grows and the amber dot pops in" src="docs/screenshots/eatpoint/splash.gif" width="240" />
</p>

EatPoint counts what you eat in **points**: one point is 100 kcal of carbs, protein or fat.
You get a daily budget of each, shared out across the meals of your day, and the app turns
points into grams for your kitchen scale. Plan the week, import menus, build a shopping list
with the people you live with, and keep everything on your phone.

> [!NOTE]
> EatPoint is a fork of [OpenNutriTracker](https://github.com/simonoppowa/OpenNutriTracker) by
> Simon Oppowa and its contributors, distributed under the same [GPLv3 license](LICENSE).
> Everything that comes from the original app is described in
> [About OpenNutriTracker](#about-opennutritracker) at the end of this page.

## What EatPoint adds

> **Status:** preview releases ([Releases](https://github.com/Grohle/EatPoint/releases)). Features marked *in development* are not in them yet.

| | |
| :-- | :-- |
| **Points ↔ grams** | One point is 100 kcal from a single macronutrient. Each food carries how its points split between carbs, protein and fat, so a meal can be planned in points and weighed in grams. |
| **Your meals, your way** | Add as many meals as you eat in a day (mid-morning, afternoon snack, before or after training…), remove the ones you skip, rename and reorder them. Each meal gets its own carb, protein and fat budget, and the meals always add up to the day. |
| **Suggested starting budget** | During setup the app suggests a daily budget from your weight, height, age, activity and goal (lean-mass method with protein first, or your calorie goal). It is always labelled as **a guide only**, not medical or dietetic advice, and every number can be changed. |
| **Overspending spread over the day** | If a meal goes over on carbs, protein or fat, the extra can be taken off the meals still ahead that day, so the day stays on budget. What you planned stays as planned; this only applies to what you actually eat. You can turn it off. |
| **Two-way amount entry** | When you log a food, the grams and points fields stay in sync. Typing points fills in practical grams for a kitchen scale (to 1 g under 30 g, 5 g up to 150 g, 10 g above), and a strip shows how the serving fits the meal. |
| **Points in the daily summary** | Home shows the points left, each macro against its budget, and each meal's points. The original calorie view is one tap away. |
| **Menu: plan and diary in one tab** | The week's days on top, and each meal is one card: what you planned (from dishes you've logged or saved before, logged in one tap and unlogged if it was a mistake, edited with suggestions for what it still lacks) and, below it, the diary's own section for that meal with all its options (edit, copy, delete, share by QR, import, sort, drag between meals). Swipe a meal, a food or a day away to delete it (the shopping list follows). One "Plan the menu" button gathers generating, importing, copying days and weeks, sharing and reminders. The shopping list is the round button in the middle of the bottom bar. |
| **Calendar** | The whole month at a glance: tap a day to slide up everyone's meals and open one in the menu, or long-press several days to delete, plan, copy or mark them as a trip. |
| **Menu generator** | Fills days and meals for you, on the phone or with AI, following your points and diet. Plan with **recipes** (every meal a recipe from the cookbook or yours), **foods** (simple plates) or **both** (one main meal of each day a recipe, the other a plate), no dish twice and each ingredient as far apart as the plan allows, with the foods you always have in a meal (milk or bread at breakfast), an optional efficient basket (what you buy reused in different dishes, days apart) and leftover lunches, and for anyone in the household. |
| **Cookbook** | 210 tasty recipes in the food database (most under 30 minutes): Spanish and Mediterranean, international, breakfasts, snacks and desserts, plant-based and high-protein. Each shows a time gauge (prep, cooking, resting), its points per serving, ingredients that scale with the servings and the method step by step. Tap any ingredient to swap it (suggestions with their points, or any food), change its amount or take it out, and points follow. **Fit to my macros** moves every amount a little (more chicken, less pasta) so one serving matches the carbs, protein and fat of a meal you pick: yours, or a household member's. Log one, plan it in the menu (the shopping list buys its ingredients) or save it as yours, with your changes. Your own recipes take prep and cooking times and a method too. |
| **Recipe with AI** | Paste a recipe or a recipe page's link, photograph one from a book or a screen, or describe what you fancy ("a quick vegan dinner with chickpeas", with chips for quick, vegan, high-protein…): the AI you set up writes it out with servings, times, ingredients in grams and the method, EatPoint finds each ingredient among your foods and the food database (the AI's estimate only as a last resort), and you review it: tap any food to change its amount, or fit a serving to your macros (or a household member's), then it opens in the editor to check and save. The recipe editor has the same **Fit to my macros** button. |
| **Menu and recipe importer** | Paste a menu as text or a table copied from a spreadsheet, open a text or CSV file, or take a photo. EatPoint finds the days, meals and foods (in English or Spanish), matches each food to your own foods or the food databases, and fills in amounts that fit each meal's points. Everything can be checked and changed before it goes into the menu. |
| **Shopping list** | Built from the week's menus, merged per ingredient and grouped by aisle, with a circle for each person who needs an item and the usual pack sizes to buy. Go back and forward between weeks or open any other week's list, tick items off, add your own (even to an empty week), share as text or export as CSV. In a household the ticks and added items reach everyone within seconds, with when it last synced and a button (or pull down) to sync now. |
| **Travel mode** | For days away from home: one tap on Home pauses the menu, the shopping list and their reminders (and, if you like, household sync and per-meal budgets), so you only log what you eat. It can start and end on dates you choose. |
| **Nutrition-label scanner** | Photograph a label to create a food. On-device text recognition reads the per-100 g values in Spanish and English, checks the calories against the macros, and opens an editor beside the photo. |
| **Optional AI assistance** | If you configure an AI provider (Anthropic, OpenAI, OpenRouter, Google Gemini with a free key, or your own server), labels and menus can also be read by it. The app asks before anything is sent, and only that photo or text is sent. |
| **Shared household** | Link phones by QR code or by sending the invite. Each member has their own colour; switch the menu to anyone's with the circle at the top, see everyone's meals in the calendar, change theirs when they allow it, turn on **Same meals for the whole household** so what you plan is planned for everyone who allows it (their portion, their diet), generate one menu for the whole household (the same dish for everyone, each with their portion and swaps for what they can't eat) and share one shopping list. Data syncs through storage you choose (a folder in your Google Drive, your own Supabase project, a Nextcloud/WebDAV folder or your own Ubuntu server, which the app can set up over SSH), always end-to-end encrypted. Google Drive needs a one-time Google setup: see [docs/google-drive.md](docs/google-drive.md). |
| **Agent connector (MCP)** | An optional Model Context Protocol server runs on the phone while the app is open, so AI agents on your Wi‑Fi can read your budget, menus and shopping list and *propose* changes for you to approve. |
| **My foods and household units** | Create foods, edit any food of the database and keep it as yours, and set what one unit weighs for you ("my tortillas are 40 g"). Amounts show in household units ("2 tortillas", "5 lonchas") from weights checked food by food against Spanish supermarket packs, and foods without a natural unit (drinks, sauces, flours) show none. |
| **Backup** | One file with everything (diary, recipes, your foods, weight, goals, points, menus, shopping lists, diet, unit weights and settings): save it on the phone, send it to Google Drive, Dropbox or any app, or copy it straight to Google Drive, now or automatically every day or week. Restore from a file or from Drive. |
| **Reminders** | Optional reminders to plan the week, shop, prepare and log. |
| **English and Spanish** | Every EatPoint screen ships complete in English and Spanish. |

## Install

Download the APK from [Releases](https://github.com/Grohle/EatPoint/releases) and open it on your
Android phone (Android 8.0 or later). `arm64-v8a` fits almost every recent phone;
`armeabi-v7a` is for older 32-bit phones. EatPoint is not on Google Play or the App Store yet.

The iOS version is parked for now; its project files are kept up to date in the repository
(see [docs/ios.md](docs/ios.md)).

EatPoint installs as its own app (`io.github.grohle.eatpoint`) and doesn't read OpenNutriTracker's
data. To bring your diary over, export it from OpenNutriTracker and import it in EatPoint.

## Screenshots

<table align="center">
  <tr>
    <td align="center" width="25%"><img alt="Today's points card: a ring with the points left, carb, protein and fat points against their budgets, and each meal's points used out of its budget" src="docs/screenshots/eatpoint/1_home_points_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Onboarding step with the suggested daily points split into carbs, protein and fat, the budget method, and the meals of the day" src="docs/screenshots/eatpoint/2_onboarding_points_en-US.png" /></td>
    <td align="center" width="25%"><img alt="List of the user's meals, each with its carb, protein and fat points, with buttons to remove and reorder them and to add a meal" src="docs/screenshots/eatpoint/3_meals_screen_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Menu tab for one day: the user's circle at the top, a Plan the menu button, and a logged breakfast whose card holds the diary's own section with its entries" src="docs/screenshots/eatpoint/4_menu_tab_en-US.png" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Today</b><br />points left, meal by meal</sub></td>
    <td align="center"><sub><b>Your points</b><br />a suggested budget, always a guide</sub></td>
    <td align="center"><sub><b>Your meals</b><br />as many as you like</sub></td>
    <td align="center"><sub><b>Menu</b><br />plan and diary in each meal</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img alt="Month calendar with a sheet slid up for one day, showing the user's meals and another household member's, each in their colour" src="docs/screenshots/eatpoint/5_calendar_day_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Review of an imported menu: days and meals matched to the user's meals, foods with amounts fitted to the points budget" src="docs/screenshots/eatpoint/6_menu_import_review_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Shopping list for one week with arrows to the weeks around it, a line saying it is shared with the household and when it last synced, and items grouped by aisle" src="docs/screenshots/eatpoint/7_shopping_list_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Travel mode sheet with an end date and switches to pause the menu, shopping list, reminders and household sync" src="docs/screenshots/eatpoint/8_travel_sheet_en-US.png" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Calendar</b><br />everyone's meals, day by day</sub></td>
    <td align="center"><sub><b>Import a menu</b><br />text, table, file or photo</sub></td>
    <td align="center"><sub><b>Shopping list</b><br />any week, shared with the household</sub></td>
    <td align="center"><sub><b>Travel mode</b><br />just log while you're away</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img alt="Sheet asking whose menu to show, with the user and another household member, and the Same meals for the whole household switch" src="docs/screenshots/eatpoint/9_whose_menu_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Another household member's menu in their own colour, with buttons to edit their meals and copy foods to the user's menu" src="docs/screenshots/eatpoint/10_member_menu_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Plan the menu sheet: generate, import, copy last week, copy a day, share the week and reminders" src="docs/screenshots/eatpoint/11_plan_menu_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Menu generator: plan with recipes, foods or both, the efficient basket, leftovers and the foods always had at breakfast" src="docs/screenshots/eatpoint/12_generator_en-US.png" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Whose menu</b><br />everyone in the household</sub></td>
    <td align="center"><sub><b>Their menu</b><br />in their colour, when they allow it</sub></td>
    <td align="center"><sub><b>Plan the menu</b><br />every way in one place</sub></td>
    <td align="center"><sub><b>Generator</b><br />recipes, foods or both</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img alt="Cookbook: a search box, filters for quick, vegan and vegetarian recipes and meals, and recipe cards with a time gauge and points per serving" src="docs/screenshots/eatpoint/13_cookbook_en-US.png" /></td>
    <td align="center" width="25%"><img alt="A cookbook recipe: its time gauge with prep and cooking minutes, points per serving, a servings stepper and the ingredients with household amounts" src="docs/screenshots/eatpoint/14_recipe_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Recipe editor with a cookbook recipe copied in, showing its nutrition and the method, one step per line" src="docs/screenshots/eatpoint/15_recipe_editor_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Sheet with the other weeks that have a shopping list, each with its items and how many were bought, and a way to pick another date" src="docs/screenshots/eatpoint/16_shopping_weeks_en-US.png" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Cookbook</b><br />quick recipes, filtered your way</sub></td>
    <td align="center"><sub><b>A recipe</b><br />time, points, servings, method</sub></td>
    <td align="center"><sub><b>Make it yours</b><br />change it and save your copy</sub></td>
    <td align="center"><sub><b>Other weeks</b><br />every list, past and coming</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img alt="Recipe with AI: text or link, photo or idea, an idea typed in with chips for quick, vegan, vegetarian, high-protein and light, and the servings" src="docs/screenshots/eatpoint/17_ai_recipe_en-US.png" /></td>
    <td align="center" width="25%"><img alt="The recipe the AI wrote: name, time gauge, servings, steps, and each ingredient with the food of the database it was found as" src="docs/screenshots/eatpoint/18_ai_recipe_found_en-US.png" /></td>
    <td align="center" width="25%"><img alt="A cookbook recipe with chicken swapped for firm tofu and the onion taken out, and a button back to the original" src="docs/screenshots/eatpoint/19_recipe_swaps_en-US.png" /></td>
    <td align="center" width="25%"><img alt="Sheet to change an ingredient: its amount, suggested swaps with their points, a search for any food and a way to take it out" src="docs/screenshots/eatpoint/20_recipe_swap_sheet_en-US.png" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Recipe with AI</b><br />from a text, a link, a photo or an idea</sub></td>
    <td align="center"><sub><b>Found, food by food</b><br />then checked in the editor</sub></td>
    <td align="center"><sub><b>Swap ingredients</b><br />and keep your version</sub></td>
    <td align="center"><sub><b>Any swap</b><br />suggested, searched or out</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img alt="Fit one serving to: a choice between me and Leo, and each meal with its carb, protein and fat points" src="docs/screenshots/eatpoint/21_recipe_fit_sheet_en-US.png" /></td>
    <td align="center" width="25%"><img alt="The pasta recipe fitted to Leo's lunch: more chicken and tomato, less pesto, each changed amount marked" src="docs/screenshots/eatpoint/22_recipe_fitted_en-US.png" /></td>
    <td width="25%"></td>
    <td width="25%"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Fit to my macros</b><br />any meal, anyone at home</sub></td>
    <td align="center"><sub><b>Fitted</b><br />the same dish, your amounts</sub></td>
    <td></td>
    <td></td>
  </tr>
</table>

<sub>Captured from the app with demo data. Spanish versions are in
<a href="docs/screenshots/eatpoint">docs/screenshots/eatpoint</a>.</sub>

## Coming next

- **More languages**, with label and menu reading in each of them.
- **On-device AI model** for labels and menus, downloaded once and used offline.
- **More scripts and alphabets** in the scanner: Chinese, Japanese, Korean, Devanagari,
  Cyrillic, Greek and Arabic.

## Disclaimer

> [!WARNING]
> EatPoint is not a medical application. Suggested budgets are a guide only and are not
> medical or dietetic advice. Consult a professional if you have any health concern; use during
> illness, pregnancy or lactation is not recommended.

## License and credits

EatPoint is licensed under the [GNU General Public License v3.0](LICENSE), like the app it is
built on. Thanks to Simon Oppowa and everyone who contributes to OpenNutriTracker.

## About OpenNutriTracker

<details>
<summary>EatPoint is built on OpenNutriTracker. Expand to read about the original app.</summary>

<br />

The links, badges, store pages, translation platform and contact details in this section
belong to the original OpenNutriTracker project, not to EatPoint.

<p align="center">
  <b>Free. Open. Cited.</b><br />
  Open-source calorie, macro, and micronutrient logging for Android and iOS.
</p>

<p align="center">
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-GPLv3-22de5f?style=flat-square" /></a>
  <a href="https://github.com/simonoppowa/OpenNutriTracker/releases"><img alt="Release" src="https://img.shields.io/github/v/release/simonoppowa/OpenNutriTracker?style=flat-square&color=22de5f" /></a>
  <a href="https://github.com/simonoppowa/OpenNutriTracker/actions/workflows/default_workflow.yml"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/simonoppowa/OpenNutriTracker/default_workflow.yml?branch=main&style=flat-square" /></a>
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android%20%7C%20iOS-lightgrey?style=flat-square" />
  <a href="https://hosted.weblate.org/engage/opennutritracker/"><img alt="Translation status" src="https://img.shields.io/weblate/progress/opennutritracker?server=https%3A%2F%2Fhosted.weblate.org&style=flat-square&color=22de5f&label=translated" /></a>
  <a href="https://github.com/simonoppowa/OpenNutriTracker/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/simonoppowa/OpenNutriTracker?style=flat-square" /></a>
  <a href="https://github.com/simonoppowa/OpenNutriTracker/issues"><img alt="Issues" src="https://img.shields.io/github/issues/simonoppowa/OpenNutriTracker?style=flat-square" /></a>
  <a href="https://github.com/simonoppowa/OpenNutriTracker/pulls"><img alt="Pull requests" src="https://img.shields.io/github/issues-pr/simonoppowa/OpenNutriTracker?style=flat-square" /></a>
</p>

<p align="center">
  <a href="https://trendshift.io/repositories/12625"><img alt="simonoppowa/OpenNutriTracker | Trendshift" src="https://trendshift.io/api/badge/repositories/12625" width="250" height="55" /></a>
  &nbsp;
  <a href="https://trendshift.io/repositories/12625"><img alt="#2 Dart Repository Of The Day | Trendshift" src="https://trendshift.io/api/badge/trendshift/repositories/12625/daily?language=Dart" width="250" height="55" /></a>
</p>

<p align="center">
  <a href="GettingStarted.md">Getting started</a>
  ·
  <a href="CONTRIBUTING.md">Contributing</a>
  ·
  <a href="https://hosted.weblate.org/engage/opennutritracker/">Translate</a>
</p>

OpenNutriTracker logs what you eat and drink against a calorie and macro target it works
out from your height, weight, age, and activity level, and keeps the record on your phone.
It is for anyone who wants the numbers without handing their eating history to a company,
whether that is losing weight, gaining it, managing a condition, or simply knowing.

### Why OpenNutriTracker

|  | |
| :-- | :-- |
| **Cited** | Calorie targets follow IOM 2005, BMI follows WHO, macros follow WHO TRS 916, activity burn follows the 2024 Compendium. The in-app Sources & References screen links every paper ([`sources_screen.dart`](lib/core/presentation/sources_screen.dart)). |
| **Careful** | The fasting timer opens with a content warning linking BEAT and NEDA, and "Not for me" is a first-class answer ([`fasting_warning_dialog.dart`](lib/features/fasting/presentation/widgets/fasting_warning_dialog.dart)). No streak guilt, and no notification you didn't ask for. The daily reminder is off until you enable it. |
| **Free** | No paid tier and no ads, with zero advertising or analytics SDKs in [`pubspec.yaml`](pubspec.yaml) to add them with. That includes the micronutrient panel the big-name trackers put behind a subscription. No investors, and GPLv3 leaves no exit that could paywall it later. |
| **Private** | No account to create. Your diary lives in AES-256-encrypted storage with the key held in the Android Keystore / iOS Keychain, every destination that receives a request is listed under [Privacy](#privacy) with what it's sent, and the release signing fingerprint is published so you can verify your download. |
| **Portable** | Export your diary, activities, tracked days, recipes, weight history and custom activity templates as JSON — or diary, activities and tracked days as CSV — re-import it, or share an entry by QR. The [export format](docs/export-format.md) documents the schema and what it leaves out. |
| **Open** | Open Food Facts, USDA FoodData Central (CC0) and the German BLS (CC BY 4.0). The backend is its own open repository you can [self-host](docs/supabase-self-hosting.md). |
| **Community driven** | Over 30 developers have already contributed code, and most merged pull requests come from someone other than the maintainer. Features and fixes arrive as user issues and PRs, across the app and its food backend, and every translation is contributed on [Weblate](https://hosted.weblate.org/engage/opennutritracker/), which needs no Dart and no local setup. |
| **Inclusive** | Non-binary calorie estimation grounded in published trans-health research, eleven languages, kcal or kJ, and screen-reader support treated as a bug when it breaks. |

### Key features

|  | Feature | |
| :--: | :-- | :-- |
| 🍎 | **Food logging** | Search, scan a barcode, or quick-add kcal, backed by Open Food Facts, USDA, and German BLS. |
| 📓 | **Food diary** | Breakfast, Lunch, Dinner, and Snack on a calendar, with per-meal kcal targets. |
| 📈 | **Trends** | Streaks, calories against your goal line, macro averages, water, and weight over time. |
| 🥕 | **Micronutrients** | Day and week views for ten nutrients, with optional reference-intake bars. |
| 🍽️ | **Meals and recipes** | Reusable recipes with photo, brand, and barcode. |
| 🏃 | **Activities and weight** | Workout catalogue or custom activities; weight trend against a target. |
| 💧 | **Water and fasting** | A home-screen water chip and an optional intermittent-fasting timer. |
| 🎨 | **Themes and units** | Material You accent on Android 12+, sixteen built-in themes, kcal or kJ. |
| 📤 | **Export and import** | JSON and CSV export, JSON import, and QR sharing. |

<details>
<summary>More detail on each feature</summary>

- **🍎 Nutritional tracking:** Log meals and snacks against a large food database: Open Food Facts plus a multi-source reference backend covering USDA FoodData Central and the German Bundeslebensmittelschlüssel (BLS), with the sources selectable in Settings → Food databases. Each entry can be searched, scanned, or added straight as a number when you already know the calorie cost.
- **📓 Food diary:** A calendar-driven diary that breaks the day into Breakfast, Lunch, Dinner, and Snack, with per-meal kcal targets (Standard, OMAD, Five-small, Mediterranean, Two-meal, or a custom share), drag-to-rearrange between meals, and sort by time or by macro contribution.
- **📈 Trends:** A current and best day-streak card, calories charted against your goal line, daily macro averages, water intake, and weight against target with an estimate of the weeks left to reach it. Switch the window between 7, 30 and 90 days or your whole history.
- **🥕 Micronutrient panel:** Day and week views for fibre, sodium, saturated fat, sugar, calcium, iron, potassium, vitamin D, vitamin B12, and magnesium, with optional Dietary Reference Intake bars from the IOM tables so you can see where you sit against the reference range.
- **🍽️ Custom meals + recipes:** Build a one-off custom meal or save a reusable recipe with photo, brand, and barcode. The recipe builder has its own ingredient picker with barcode scanning so you can compose meals from real products without leaving the screen.
- **⚡ Quick add:** When you already know roughly how much you ate, skip the search flow entirely. Quick add takes a title plus kcal (and optional macros) and logs it straight to the meal section.
- **📷 Barcode scanner:** Scan packaged items for instant lookup, paste a barcode manually when the camera struggles, or attach a barcode to a custom meal so future scans recognise your own foods.
- **🏃 Activities:** Log workouts from a categorised activity catalogue or define your own custom activities with direct kcal entry and reusable templates.
- **💧 Water tracker:** A water chip on the home screen with quick-add increments, an editable goal, and undo for the last entry.
- **⏱️ Fasting timer:** Optional intermittent-fasting timer with content-warning gate, a home chip showing time remaining, and a completion notification when you reach your window.
- **⚖️ Weight history:** Capture weight during onboarding and on demand, see the trend on a chart with a dashed line at your target weight, and optionally taper the calorie goal as you approach it.
- **🎨 Material You + theme picker:** Adopt the system accent colour on Android 12+, or pick from sixteen built-in presets. The app icon adapts to iOS dark and tinted appearances and to Android themed icons.
- **🔢 kcal or kJ:** Switch the energy unit globally; every diary entry, target, and chart reflects the choice.
- **📤 Export and import:** Export your diary entries, activities, tracked days, recipes, weight history and custom activity templates to a JSON zip (recipe and custom-meal photos included), or diary, activities and tracked days as a CSV zip — you pick one format, the bundle carries only that one ([bundle format](docs/export-format.md)). Paste a JSON blob to import meals, and share a single meal or activity as a QR code another phone can scan. Your profile, custom-meal catalogue, water and fasting history stay out of the bundle.

</details>

### Privacy

No account, no sign-in, no analytics, no ads. Your profile, diary, activities, weight, water and fasting history, custom meals, and recipes live in local [Hive](https://pub.dev/packages/hive_ce) boxes encrypted with AES-256. The key is generated on first launch, kept in the Android Keystore / iOS Keychain, and never transmitted ([source](lib/core/utils/secure_app_storage_provider.dart)). **Settings → Delete all my data** wipes the active profile. Formal policy: [Data Protection](https://www.iubenda.com/privacy-policy/53501884).

**What leaves your device.** These destinations, nothing else, and the last five only if you turn them on — plus one more, set out below, if you point the app at a server of your own:

| Destination | When | What is sent |
| :-- | :-- | :-- |
| [Open Food Facts](https://world.openfoodfacts.org/) | Food search, barcode scan, or whenever a food's photograph is shown — in search results, on a meal screen, and on the diary card of a meal you have already logged | The search term or barcode. A word search also sends your device's **language** code to rank results; the fallback search and the barcode lookup send no locale at all. Your **country is never sent** — the country boost is applied on your device, to the results that come back. A photograph's address contains that product's barcode. Searches and product lookups identify the app by name, platform and version; photograph downloads do not |
| Supabase reference backend | Food search | The text you typed; your **device's** language code, when it is one the backend has food names in; and which food databases you have left switched on — that list travels on every search, because onboarding starts one of the five off |
| [Google Drive](https://www.google.com/drive/) | **Only if you choose it**: for a household that syncs through Drive, and for backups copied to Drive (now, or automatically when you turn that on) | Household: each member's encrypted menu file. Backups: the backup file (your app data and EatPoint settings, not the household), into an "EatPoint backups" folder of your own Drive; the latest 10 are kept |
| [GitHub](https://github.com/Grohle/EatPoint/releases) (EatPoint) | When the app opens, unless Settings → Updates → Check when opening the app is off; and when you tap Check now. Downloading an update opens it in your browser | One request for the public list of EatPoint releases. No account, identifier or data of yours is sent; GitHub sees the request like any web visit |
| App Store (iOS) / Google Play (Android) | Opening Settings → About → Support OpenNutriTracker, and leaving a tip there. On Android also at every start, to finish a tip an earlier run left open | A request for the three tips' store prices. A tip's payment goes to Apple or Google and never passes through the app, which sees only the tip's product ID, the purchase status and a purchase token it does not store |
| [Anthropic](https://www.anthropic.com/) | **Only if you save your own API key and pick Anthropic** | The meal line you type on the multi-item add screen, or a meal photo you choose to read there, and your app language |
| [OpenAI](https://openai.com/) | **Only if you save your own API key and pick OpenAI** | As the Anthropic row, plus the model you chose |
| [OpenRouter](https://openrouter.ai/) | **Only if you save your own API key and pick OpenRouter** | As the Anthropic row, plus the model you chose |
| └ the vendor serving it | | Named in Settings; pinned, so it is the vendor the model names |
| [Google Gemini API](https://ai.google.dev/gemini-api/terms) | **Only if you tap "Use Google Gemini (free)" or enter Google's Gemini address (`generativelanguage.googleapis.com`) as your own server** — from the moment you type it, as the own-server row below describes | As that row: the meal line or photo, your app language, and the model name you typed. Google receives it under its Gemini API terms: on unpaid use it may use it to improve its products and machine learning, and human reviewers may read it; on paid use, and on all use in the EEA, Switzerland and the UK, it does not, but logs it for a limited time to detect misuse |
| [Sentry](https://sentry.io) | **Only if you opt in** | Crash traces, app and OS version, device model |

**And one destination this project cannot name.** Every row above is a company with a published policy you can hold it to. If you point the app at a server you run, the destination is a machine of your choosing — so this row states a **rule** rather than a party. It is set apart deliberately: an open-ended entry in the list above would weaken the closed-list promise the list exists to make. It earns a place anyway, because burying the most privacy-relevant destination in prose would read as evasive.

| Destination | When | What is sent |
| :-- | :-- | :-- |
| **The address you entered, and nothing else** | **From the moment you type a server address in Settings, not from when you save it** — when you change the address and leave the field, when you press *Load models*, when you save (the setup check), and each time a meal line or photo is read | A models-list request when you change the address or press *Load models*; a fixed example line and a bundled photograph on save; otherwise the meal line or the photo, your app language, and the model name you typed |

This is the one row you can falsify yourself: your own server's access log settles it, where no user can ever settle a claim about a vendor's retention. **No third party receives anything on this path**, unless the address is Google's Gemini API, which is not a server you run: that is the Google row above, and the app names Google before you agree. Either way the data does not stay put. It leaves the device, to the address you named, and the app will not send it in the clear to anything that is not a private address.

**AI meal assistance is marked Experimental**, and that is a claim about stability rather than accuracy: the feature may change or be removed, and the providers and models offered may change with it. It stops being experimental when two things hold — a model has been screened against a real corpus of photographs containing no food ([#719](https://github.com/simonoppowa/OpenNutriTracker/issues/719) ran on five images, only one of them a photograph), and one release cycle passes with no provider or model dropped from the curated list. Until both are true the label stays, so that removing it is something you can check rather than something that felt right.

**Neither test can be run against a server you run yourself**, so the exit condition above is about the three hosted providers and does not cover that path. The project has never seen the model on your machine and there is no curated list for it to be dropped from. What stands in for a screen there is the setup check in Settings: it asks your server to read one meal line and one sample photograph, and reports what came back — so the camera is offered only after a photograph has actually been read once, and stops being offered when your server says it cannot.

**AI meal assistance** is off until you supply your own API key, or the address of a server you run, in **Settings → AI meal assistance** — a server of your own needs an address and a model name, not a key. It can be paused without removing the credential. **Settings → Show AI Features** hides it altogether — the Snap meal tile, the AI badges and the AI meal assistance row — and while it is off nothing is sent to a model, even with a key saved; typed meals are read by the offline parser. Where there is a key, it is held in the Android Keystore / iOS Keychain and never leaves the device except as the request header it authenticates; a server of your own has an address there instead, held the same way. The project never sees either and does not pay for a provider's use. Only the line you type, or a photo you explicitly pick, is sent — never your diary, profile, or history.

**Three providers, and they differ along two axes that do not line up.** Anthropic and OpenAI are reached directly; OpenRouter is a **broker**, so a request touches OpenRouter *and* the vendor serving your chosen model — two destinations, not one. Every curated OpenRouter model is pinned to the vendor named beside it in Settings, with fallbacks off, so that vendor is the one that answered; without a pin a request for a Claude model is routinely served by someone else, which is why the pin exists. The OpenRouter list reaches two vendors — Anthropic and OpenAI — so on that path the vendor is a per-model choice rather than a property of the provider. A key is stored per provider, so switching back does not mean finding a credential again.

Retention cuts the other way. Anthropic states images are not stored beyond the request — with one exception, below. OpenRouter keeps content only to route it, *except as required for abuse detection, security, billing or legal compliance*. And **OpenAI keeps API inputs and outputs for up to 30 days** by default, longer where law requires it or where reasonably necessary to protect its services or a third party from harm. **Being reached directly is not the same as keeping less.**

**On the broker path the two stack**, because a request lands at both destinations: OpenRouter's promise covers OpenRouter's own handling, and the vendor serving your model then keeps what it receives under its own policy. So choosing an OpenAI model through OpenRouter gets OpenRouter's routing promise *and* OpenAI's 30 days — and choosing an Anthropic one gets the ephemerality below, exception included. The serving vendor is named in Settings on every row precisely because it decides this.

**One thing is still unique to the OpenRouter path.** An account-level identity is forwarded to the serving vendor on every request and cannot be switched off — because you hold one key, it works as a stable per-user handle at that vendor. Neither direct path forwards one: OpenAI's `safety_identifier` is documented optional and the app does not send it.

**Reading a meal photo** is the same feature with a camera instead of a keyboard, and is offered once a key or address is enabled — for a server you run, only after the setup check above has read a photograph successfully. The photo is encoded in memory, sent for that one request, and then unreachable — it is never written to the app's documents directory, so it is not in your exports and cannot be shown again. The system photo picker does hand the app a temporary copy in its cache; the app attempts to delete that as soon as the photo is encoded, whether or not the request succeeded — best effort, so on the rare occasion the delete fails the copy stays in the cache until the OS clears it. **On the Anthropic-direct path**, Anthropic's [vision documentation](https://platform.claude.com/docs/en/build-with-claude/vision) states images are *"ephemeral and not stored beyond the duration of the API request"* and are not used to train models. **That default has one exception, stated by Anthropic itself, and it is about retention, not training:** its [retention documentation](https://platform.claude.com/docs/en/manage-claude/api-and-data-retention) states that content flagged by its automated trust-and-safety systems may be retained for up to two years regardless of the ephemeral promise, to enforce its Usage Policy. That sentence — ephemeral, with this exception — is Anthropic's and does not travel: via OpenRouter or OpenAI the applicable promise is the weaker one above, and the two are weaker in different ways.

The model reads *language*, not nutrition: it returns a food name and, when you stated one, an amount. **Every calorie and macro still comes from the food databases below**, so "every number is cited" holds whether or not you enable this. The request carries a tool schema with no nutrition fields ([#633](https://github.com/simonoppowa/OpenNutriTracker/issues/633)), so the model has nowhere to put an estimated calorie count, and whatever it returns is held to the same bounds the offline parser enforces.

From a photo the rule is tighter still: it may **count** what it can see (two eggs, three sausages) but never **measure**. Nothing in a photograph states a weight, so a gram figure read off a picture would be a guess arriving with the same confidence as a number you typed. Any amount that comes back carrying a unit is discarded along with its number, and the row falls to the ordinary default for you to set.

**How it is built** is documented separately. [The AI implementation](docs/ai-architecture.md) walks a typed meal and a photo end to end, maps the request paths, and shows where each rule above is enforced — the nutrition rule, for one, is a single schema constant with no such field in it, re-checked in Dart against a reply that ignored the schema entirely. This section states what the app promises; that page states how it is made to hold, and defers back here wherever the two touch.

[USDA FoodData Central](https://fdc.nal.usda.gov/), the German [BLS](https://www.blsdb.de), INDB and TBCA are where the food *data* comes from, not places your device talks to. Those datasets are ingested into the Supabase backend ahead of time ([self-hosting guide](docs/supabase-self-hosting.md)), so a search reaches that backend and stops there. Settings → Food databases chooses which datasets a search covers. Five are selectable today, with INDB and TBCA in the schema but not yet carrying data ([`sp_const.dart`](lib/features/add_meal/data/dto/sp/sp_const.dart)).

Searches and product lookups to Open Food Facts carry a User-Agent naming the app, platform, and version; photograph downloads do not. Requests to the Supabase backend carry the Supabase SDK's own client headers instead. **The app generates no user or device identifier and sends none** — but a request still arrives from somewhere, and the Supabase gateway logs the address it came from along with a coarse location and a fingerprint of the TLS connection, kept for 24 hours. Search results are cached locally and pruned after 90 days.

**Crash reporting** is off until you enable it, and initializes only in release builds (`_runAppWithSentryReporting` in [`lib/main.dart`](lib/main.dart), reached only when `kReleaseMode && hasAcceptedAnonymousData`; the options are set in `configureSentryOptions`, [`lib/core/utils/sentry_config.dart`](lib/core/utils/sentry_config.dart)). `sendDefaultPii` stays `false`, so no username, email, or IP-derived identity is attached. Disabling it, or deleting your data, closes the SDK immediately.

**Permissions:** camera (barcode scanning, meal photos), photo library (meal photos, exports), notifications (daily reminder, fasting timer), internet (food lookups), receive-boot-completed (re-registering the reminder after a reboot), microphone and speech recognition (dictating a meal on the Describe fields, only after you tap the microphone there; the app records and sends no audio itself, but the platform recognizer may process it on Apple's or Google's servers), and on Android billing and network state (Google Play Billing, for the optional tips on the Support page). Health data — workouts, and on iOS the body fat percentage — is read only if you turn on workout import under Settings → Health sync, which is off by default; the access is read-only, nothing is ever written back to Health Connect or Apple Health, and the imported workouts stay on your device. No location or contacts access.

**Not collected:** no account, email, or phone number. The backend is read with an anonymous key and there is no sign-in path. No advertising ID and no cross-app tracking: `NSPrivacyTracking` is `false` with an empty tracking-domains list, and crash and performance data are declared *not linked to the user* ([`PrivacyInfo.xcprivacy`](ios/Runner/PrivacyInfo.xcprivacy)).

<details>
<summary><b>Verifying APK signatures</b></summary>

If you are side-loading an OpenNutriTracker APK from GitHub Releases, or from F-Droid once the app is published there, you may want to confirm that the file you downloaded was signed by the same key used for every official release, rather than by someone who intercepted the download or repackaged the app.

The official SHA256 fingerprint of the Android release signing certificate is:

```
SHA256: 84:E8:60:74:EC:7E:DA:BB:10:F2:01:79:86:DD:F0:9E:53:1C:AF:7A:73:08:0A:C1:17:2B:80:C4:9C:62:08:27
```

To verify a downloaded APK against that fingerprint, run:

```sh
apksigner verify --print-certs /path/to/opennutritracker.apk
```

The `SHA-256` line in the output should match the value above exactly.

</details>

### Translations

OpenNutriTracker is translated on [Hosted Weblate](https://hosted.weblate.org/engage/opennutritracker/). Translating needs no local setup and no Dart. Pick a language, edit the strings in the browser, and Weblate sends the result back to this repository as pull requests.

<p align="center">
  <a href="https://hosted.weblate.org/engage/opennutritracker/"><img alt="Translation status per language" src="https://hosted.weblate.org/widget/opennutritracker/multi-auto.svg" /></a>
</p>

Any language can be started on the [Weblate project page](https://hosted.weblate.org/projects/opennutritracker/); it ships in the app once it is about 90 % translated. The source strings live in [`lib/l10n/intl_en.arb`](lib/l10n/intl_en.arb); see [CONTRIBUTING.md](CONTRIBUTING.md) for how strings and languages are added.

### What people say

> This app has a user-friendly interface and is unburdened by the ridiculous (and constant) cash-grabbing that is chronic across health and wellness apps. As someone suffering from extreme subscription fatigue — I'm not a walking wallet! — this nutrition tracker is a breath of fresh air.

— **Ai C.**, Google Play ★★★★★

> No ads, no paywalls, no bloat, no bs. You can export your data at any moment, or import some from somewhere else, no questions asked. I have experienced no bugs in these last few months. Developers are still active on the repo, so I'm expecting it to get even better.

— **App Store review** ★★★★★

> The most recent version puts this open source nutrition tracker among the best resources out there — all while respecting your privacy through free and open source software. If you care about your fitness and care about having control of your data, look no further!

— **App Store review** ★★★★★

> Excellent simple app without ads that gets the job done. I have legit lost over 10 kg using this app.

— **Esko E.**, Google Play ★★★★★

> Simple, fast and very functional. Finally I don't have to sell my soul to MyFitnessPal ;)

— **Frederic-Leon C.**, Google Play ★★★★★

Reviews are lightly trimmed for length; the full text is on the [App Store](https://apps.apple.com/us/app/opennutritracker/id6451490901) and [Google Play](https://play.google.com/store/apps/details?id=com.opennutritracker.ont.opennutritracker) listings. Bug reports and feature requests belong in the [issue tracker](https://github.com/simonoppowa/OpenNutriTracker/issues), which gets read faster than a review does.

### Mentions

> I've got my OpenNutriTracker here, my open-source calorie counter. Support open-source apps. No ads, no subscriptions, and I don't send my data to anyone — everything stays here.

— [**Cadê a Chave?**, Ep. 1773](https://www.youtube.com/watch?v=DPLtsx-f6Ro&t=498s) (at 8:18), the vlog channel run by the team behind [Coisa de Nerd](https://www.youtube.com/@coisadenerd), one of Brazil's largest tech channels at 11M+ subscribers. Translated from the Portuguese by a contributor in [#375](https://github.com/simonoppowa/OpenNutriTracker/issues/375).

| Where | What |
| :-- | :-- |
| [Trendshift](https://trendshift.io/repositories/12625) | Ranked #2 Dart Repository of the Day |
| [It's All Widgets!](https://itsallwidgets.com/opennutritracker) | Featured in the Flutter app showcase |
| [AlternativeTo](https://alternativeto.net/software/myfitnesspal/?license=opensource) | Currently the top-ranked open-source MyFitnessPal alternative |

If you have written or talked about OpenNutriTracker somewhere, open an issue or a pull request and it can go on this list.

### Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for the project's conventions, including the requirement to target the `develop` branch and the steps for adding localized strings.

Other ways to help — rating, sharing, translating, or leaving a tip — are listed in the app under **Settings → About → Support OpenNutriTracker**.

Built with Flutter and Dart, following a clean-architecture split (data / domain / presentation) with `flutter_bloc` for state, `get_it` for dependency injection, and encrypted `hive_ce` boxes for local storage. [AGENTS.md](AGENTS.md) is the full architecture and conventions reference.

**Getting started:** see [GettingStarted.md](GettingStarted.md) for setting up a local build.

**Data export format:** the export bundle (Settings → Export / Import App Data → Export) is documented at [`docs/export-format.md`](docs/export-format.md), covering both the JSON schema and the CSV companion the import / export round-trip uses.

**Food database backend:** the multi-source food database lives in its own repository, [OpenNutriTracker-Backend](https://github.com/simonoppowa/OpenNutriTracker-Backend), which holds the schema, import pipeline, and translation tooling. Self-hosting it and pointing a local build at your own Supabase project is documented at [`docs/supabase-self-hosting.md`](docs/supabase-self-hosting.md).

Thanks to all the contributors:

<a href="https://github.com/simonoppowa/OpenNutriTracker/graphs/contributors">
<img src="https://contrib.rocks/image?repo=simonoppowa/OpenNutriTracker" />
</a>

### Disclaimer

> [!WARNING]
> OpenNutriTracker is not a medical application. All data provided is not validated and
> should be used with caution. Please maintain a healthy lifestyle and consult a
> professional if you have any problems. Use during illness, pregnancy or lactation is
> not recommended.

> [!NOTE]
> The application is still under construction. Errors, bugs and crashes might occur.

### Acknowledgments

The food database used in OpenNutriTracker is powered by [Open Food Facts](https://world.openfoodfacts.org/) together with a multi-source reference backend hosted in Supabase: [USDA FoodData Central](https://fdc.nal.usda.gov/) (CC0) and the [Bundeslebensmittelschlüssel](https://www.blsdb.de) 4.0 (CC BY 4.0, © Max Rubner-Institut), with the [Anuvaad INDB](https://anuvaad.org.in) (CC BY 4.0) and [TBCA Brazil](https://www.tbca.net.br) (USP/FoRC) prepared as future sources. The schema and import pipeline live in the [OpenNutriTracker-Backend](https://github.com/simonoppowa/OpenNutriTracker-Backend) repository; self-hosting is documented in [`docs/supabase-self-hosting.md`](docs/supabase-self-hosting.md).

Dietary Reference Intake values for the micronutrient panel come from the U.S. National Academies' Institute of Medicine tables. The in-app Sources & References screen (one tap from the home calorie ring or the profile BMI card) lists the peer-reviewed sources used for energy needs, BMI classification, macro distribution, MET activity calories, and non-binary calorie estimation.

### License

This project is licensed under the GNU General Public License v3.0. See the [LICENSE](LICENSE) file for more information.

### Contact

For questions, suggestions, or collaborations, contact the maintainer:

**Simon Oppowa**

- GitHub: [@simonoppowa](https://github.com/simonoppowa)
- Email: [opennutritracker-dev@pm.me](mailto:opennutritracker-dev@pm.me)

</details>
