import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/dbo/recipe_dbo.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_checker.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/recipes/domain/catalogue_recipe.dart';

import '../../helpers/hive_test_setup.dart';

/// EatPoint's cookbook, read from the published food database.
void main() {
  late FoodDatabase db;

  setUpAll(() {
    final manifest =
        jsonDecode(File('data/food_db/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    db = FoodDatabase.parseGzip(
      File('data/food_db/${manifest['file']}').readAsBytesSync(),
    );
    expect(manifest['recipes'], db.recipes.length);
  });

  DbRecipe recipe(String slug) => db.recipeByCode('eatpoint-recipe:$slug')!;

  test('every recipe is complete: times, method in both languages, '
      'weighed ingredients found in the database', () {
    expect(db.recipes.length, greaterThanOrEqualTo(50));
    for (final r in db.recipes) {
      expect(r.nameEs, isNotEmpty, reason: r.id);
      expect(r.nameEn, isNotEmpty, reason: r.id);
      expect(r.activeMinutes, greaterThan(0), reason: r.id);
      expect(r.servings, greaterThan(0), reason: r.id);
      expect(r.stepsEs, isNotEmpty, reason: r.id);
      expect(r.stepsEn.length, r.stepsEs.length, reason: r.id);
      expect(r.meals, isNotEmpty, reason: r.id);
      for (final i in r.ingredients.where((i) => !i.toTaste)) {
        expect(db.byId(i.foodId), isNotNull, reason: '${r.id} ${i.foodId}');
      }
      final perServing = r.kcal * r.servingGrams / 100;
      expect(perServing, inInclusiveRange(50, 900), reason: r.id);
    }
  });

  test('most recipes are quick to make', () {
    double share(int minutes) =>
        db.recipes.where((r) => r.activeMinutes <= minutes).length /
        db.recipes.length;
    expect(db.recipes.length, greaterThanOrEqualTo(150));
    expect(share(30), greaterThan(0.6));
    expect(share(45), greaterThan(0.8));
    expect(share(70), 1);
  });

  test('vegan and vegetarian come from the ingredients', () {
    expect(recipe('dal-lentejas-rojas').vegan, isTrue);
    expect(recipe('shakshuka').vegan, isFalse);
    expect(recipe('shakshuka').vegetarian, isTrue);
    expect(recipe('shakshuka').allergens, contains(DietTrait.egg));
    expect(recipe('pollo-ajillo').vegetarian, isFalse);
    expect(
      recipe('espaguetis-ajo-gambas').allergens,
      contains(DietTrait.crustacean),
    );
  });

  test('search finds recipes by name or ingredient; names only when asked', () {
    final byIngredient = db.searchRecipes('garbanzos', languageCode: 'es');
    expect(
      byIngredient.map((r) => r.slug),
      contains('buddha-bowl-boniato-garbanzos'),
    );
    expect(byIngredient.first.name('es').toLowerCase(), contains('garbanzos'));

    final named = db.searchRecipes('tofu', languageCode: 'es', namesOnly: true);
    expect(named, isNotEmpty);
    for (final r in named) {
      expect(r.name('es').toLowerCase(), contains('tofu'));
    }
    // Chilli sin carne has soy, not tofu.
    expect(named.map((r) => r.slug), isNot(contains('chili-sin-carne')));

    final all = db.searchRecipes('');
    expect(all.length, db.recipes.length);
    for (var i = 1; i < all.length; i++) {
      expect(
        all[i].activeMinutes,
        greaterThanOrEqualTo(all[i - 1].activeMinutes),
      );
    }
  });

  test('a recipe logs as a dish with a serving', () {
    final r = recipe('pasta-pesto-pollo');
    final meal = r.toMealEntity('es');
    expect(meal.code, 'eatpoint-recipe:pasta-pesto-pollo');
    expect(meal.source, MealSourceEntity.recipe);
    expect(meal.name, 'Pasta al pesto con pollo y tomate');
    expect(meal.servingQuantity, closeTo(r.totalGrams / 2, 0.01));
    expect(meal.nutriments.energyKcal100, r.kcal);
  });

  test('saving it as mine keeps the method, times and nutrition, and '
      'scales to the servings chosen', () {
    final r = recipe('shakshuka');
    final mine = CatalogueRecipe.toRecipeEntity(
      r,
      db,
      'es',
      toTasteLabel: (items) => 'Al gusto: $items.',
      tags: const ['Desayuno'],
    );
    expect(mine.id, isEmpty); // the editor saves it as a new recipe
    expect(mine.name, 'Shakshuka (huevos en salsa de tomate)');
    expect(mine.sourceCode, r.code);
    expect(mine.steps, r.stepsEs);
    expect(mine.prepMinutes, r.prepMinutes);
    expect(mine.cookMinutes, r.cookMinutes);
    expect(mine.servingsCount, 2);
    expect(mine.tags, ['Desayuno']);
    expect(mine.description, 'Al gusto: Comino, Pimentón, Sal.');
    expect(mine.totalWeightG, closeTo(r.totalGrams, 0.5));
    expect(
      mine.aggregatedNutrimentsPer100.energyKcal100,
      closeTo(r.kcal, r.kcal * 0.01),
    );
    expect(mine.ingredients.first.snapshotMeal.name, 'Aceite de oliva');

    final forFour = CatalogueRecipe.toRecipeEntity(r, db, 'es', servings: 4);
    expect(forFour.servingsCount, 4);
    expect(forFour.totalWeightG, closeTo(r.totalGrams * 2, 1));
  });

  test('the shopping list buys its ingredients, by their recipe names', () {
    final r = recipe('ensalada-alubias-atun');
    final whole = CatalogueRecipe.forShopping(r, db, r.totalGrams, 'es');
    expect(whole.map((i) => i.meal.name), contains('Atún al natural'));
    expect(
      whole.fold<double>(0, (sum, i) => sum + i.grams),
      closeTo(r.totalGrams, 0.5),
    );
    final half = CatalogueRecipe.forShopping(r, db, r.totalGrams / 2, 'es');
    expect(half.first.grams, closeTo(whole.first.grams / 2, 0.01));
  });

  test('steps, times and origin survive storage', () async {
    final r = CatalogueRecipe.toRecipeEntity(
      recipe('gazpacho'),
      db,
      'en',
    ).copyWith(id: 'mine-1');
    // JSON (backups).
    final back = RecipeEntity.fromDBO(
      RecipeDBO.fromJson(
        jsonDecode(jsonEncode(r.toDBO().toJson())) as Map<String, dynamic>,
      ),
    );
    expect(back.steps, r.steps);
    expect(back.prepMinutes, 15);
    expect(back.cookMinutes, 0);
    expect(back.sourceCode, 'eatpoint-recipe:gazpacho');

    // Hive (the phone's storage).
    final dir = await Directory.systemTemp.createTemp('recipes_db_test');
    addTearDown(() => dir.delete(recursive: true));
    Hive.init(dir.path);
    registerHiveAdaptersOnce();
    final box = await Hive.openBox<RecipeDBO>('recipes');
    await box.put(r.id, r.toDBO());
    await box.close();
    final reopened = await Hive.openBox<RecipeDBO>('recipes');
    final stored = RecipeEntity.fromDBO(reopened.get('mine-1')!);
    expect(stored.steps, r.steps);
    expect(stored.prepMinutes, 15);
    expect(stored.cookMinutes, 0);
    expect(stored.sourceCode, 'eatpoint-recipe:gazpacho');
    expect(stored.name, 'Andalusian gazpacho');
    await reopened.close();
  });

  test('a recipe with swaps keeps them when saved to the phone', () async {
    final r = recipe('tacos-pollo-pico-gallo');
    final chicken = r.ingredients.indexWhere(
      (i) => i.nameEs == 'Pechuga de pollo',
    );
    final onion = r.ingredients.indexWhere((i) => i.nameEs == 'Cebolla');
    final tofuSwap = r.ingredients[chicken].swaps.firstWhere(
      (w) => w.nameEs == 'Tofu firme',
    );
    final tofu = db.byId(tofuSwap.foodId)!;
    final changes = {
      chicken: IngredientChange.swap(
        tofu.toMealEntity('es'),
        'Tofu firme',
        250,
      ),
      onion: const IngredientChange.removed('Cebolla'),
    };
    final mine = CatalogueRecipe.toRecipeEntity(
      r,
      db,
      'es',
      changes: changes,
      changesLabel: (items) => 'Cambios: $items.',
      without: (name) => 'sin $name',
    ).copyWith(id: 'tacos-tofu');
    expect(mine.ingredients.map((i) => i.snapshotMeal.name), [
      'Tortillas de maíz',
      'Tofu firme',
      'Tomate',
      'Cilantro',
      'Zumo de lima',
      'Aguacate',
      'Aceite de oliva',
    ]);
    expect(
      mine.description,
      'Cambios: Pechuga de pollo → Tofu firme (250 g), sin Cebolla.',
    );
    final changed = CatalogueRecipe.mealFor(r, db, 'es', changes: changes);
    expect(changed.code, 'eatpoint-recipe-changed:tacos-pollo-pico-gallo');
    expect(changed.nutriments.energyKcal100, isNot(r.kcal));

    final dir = await Directory.systemTemp.createTemp('swaps_test');
    addTearDown(() => dir.delete(recursive: true));
    Hive.init(dir.path);
    registerHiveAdaptersOnce();
    final box = await Hive.openBox<RecipeDBO>('recipes_swaps');
    await box.put(mine.id, mine.toDBO());
    await box.close();
    final reopened = await Hive.openBox<RecipeDBO>('recipes_swaps');
    final stored = RecipeEntity.fromDBO(reopened.get('tacos-tofu')!);
    expect(stored.ingredients[1].snapshotMeal.name, 'Tofu firme');
    expect(stored.ingredients[1].convertedAmountG, 250);
    expect(stored.description, mine.description);
    expect(stored.totalWeightG, closeTo(mine.totalWeightG, 0.01));
    await reopened.close();
  });

  test('ingredients offer swaps from the database', () {
    final swaps = recipe('pollo-ajillo').ingredients.first.swaps;
    expect(swaps.map((w) => w.nameEs), contains('Tofu firme'));
    for (final r in db.recipes) {
      for (final i in r.ingredients) {
        for (final w in i.swaps) {
          expect(db.byId(w.foodId), isNotNull, reason: '${r.id} ${w.foodId}');
          expect(w.foodId, isNot(i.foodId));
        }
      }
    }
  });
}
