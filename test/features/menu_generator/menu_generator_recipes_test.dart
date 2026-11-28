import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_checker.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_profile.dart';
import 'package:opennutritracker/features/diet_profile/domain/food_facts.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/menu_generator/data/menu_generator_sources.dart';
import 'package:opennutritracker/features/menu_generator/domain/menu_generator.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';

/// EatPoint 0.7.1: the generator plans whole recipes (the cookbook's and
/// the user's), keeps each ingredient as far apart as it can, and the
/// efficient basket reuses ingredients in different dishes, days apart.
void main() {
  late FoodKnowledge knowledge;
  late List<GenFood> pool;
  late List<GenRecipe> recipes;
  late Map<String, GenRecipe> byName;
  final slots = [...MealSlot.builtIn()];
  final days = [for (var i = 0; i < 14; i++) DateTime(2026, 11, 23 + i)];

  setUpAll(() {
    knowledge = FoodKnowledge.parse(
      File(FoodKnowledge.assetPath).readAsStringSync(),
    );
    FoodKnowledge.setInstance(knowledge);
    final manifest =
        jsonDecode(File('data/food_db/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final db = FoodDatabase.parseGzip(
      File('data/food_db/${manifest['file']}').readAsBytesSync(),
    );
    pool = [
      for (final f in knowledge.foods)
        GenFood.of(f.toMealEntity('es'), knowledge: knowledge),
    ];
    recipes = MenuGeneratorPool.recipes(
      knowledge,
      'es',
      database: db,
      own: const [],
    );
    byName = {for (final r in recipes) r.name: r};
  });

  GeneratedMenu run({
    int seed = 1,
    bool efficient = false,
    DietChecker? checker,
    DietStyle diet = DietStyle.omnivore,
    bool useRecipes = true,
  }) => MenuGenerator.generate(
    slots: slots,
    nameOf: (s) => s.baseType.name,
    pool: pool,
    recipes: recipes,
    options: MenuGeneratorOptions(
      days: days,
      seed: seed,
      efficient: efficient,
      checker: checker,
      diet: diet,
      useRecipes: useRecipes,
    ),
  );

  List<GenRecipe> dishesOf(GeneratedMenu g) => [
    for (final d in g.menu.days)
      for (final m in d.meals)
        for (final f in m.foods) ?byName[f.name],
  ];

  /// The ingredients of each day's recipes.
  List<Set<String>> ingredientsByDay(GeneratedMenu g) => [
    for (final d in g.menu.days)
      {
        for (final m in d.meals)
          for (final f in m.foods) ...?byName[f.name]?.ingredients,
      },
  ];

  int consecutiveRepeats(GeneratedMenu g) {
    final days = ingredientsByDay(g);
    var n = 0;
    for (var i = 1; i < days.length; i++) {
      n += days[i].intersection(days[i - 1]).length;
    }
    return n;
  }

  test('recipes know their protein, ingredients and meals', () {
    expect(recipes.length, greaterThanOrEqualTo(150));
    final tacos = byName['Tacos de pollo con pico de gallo']!;
    expect(tacos.kind, ProteinKind.poultry);
    expect(tacos.meals, containsAll(['lunch', 'dinner']));
    // Oil, salt and spices are not counted as repeats.
    expect(tacos.ingredientNames, isNot(contains('Aceite de oliva')));
    expect(tacos.ingredientNames, contains('Aguacate'));
    expect(byName['Dal de lentejas rojas con coco']!.kind, ProteinKind.legume);
    expect(
      byName['Salmón teriyaki con arroz y brócoli']!.kind,
      ProteinKind.oilyFish,
    );
  });

  test('lunches and dinners are whole recipes, none twice in two weeks', () {
    for (final seed in [1, 2, 3]) {
      final g = run(seed: seed);
      for (final d in g.menu.days) {
        for (final m in d.meals.where(
          (m) => m.label == 'lunch' || m.label == 'dinner',
        )) {
          // The recipe, and a starch beside a dish with hardly any carbs.
          expect(m.foods.length, inInclusiveRange(1, 2), reason: '$seed');
          final recipe = byName[m.foods.first.name]!;
          expect(m.dish, recipe.name);
          if (m.foods.length == 2) {
            expect(
              recipe.dish.meal.nutriments.pointsProfile!.carbShare,
              lessThan(0.2),
            );
          }
        }
      }
      final names = dishesOf(g).map((r) => r.name).toList();
      expect(names.toSet().length, names.length, reason: 'seed $seed');
      expect(g.foods[names.first]?.meal.code, startsWith('eatpoint-recipe:'));
    }
  });

  test('ingredients come back as far apart as the plan allows', () {
    for (final efficient in [false, true]) {
      var total = 0;
      for (final seed in [1, 2, 3, 4]) {
        total += consecutiveRepeats(run(seed: seed, efficient: efficient));
      }
      // About 90 ingredients over two weeks: barely any on two days running.
      expect(total / 4, lessThan(5), reason: 'efficient: $efficient');
    }
  });

  test('the efficient basket reuses ingredients in different dishes', () {
    var normal = 0, efficient = 0;
    for (final seed in [1, 2, 3, 4]) {
      Set<String> all(GeneratedMenu g) => {
        for (final r in dishesOf(g)) ...r.ingredients,
      };
      normal += all(run(seed: seed)).length;
      final e = run(seed: seed, efficient: true);
      efficient += all(e).length;
      final names = dishesOf(e).map((r) => r.name).toList();
      expect(names.toSet().length, names.length, reason: 'no dish twice');
    }
    expect(efficient, lessThan(normal * 0.9));
  });

  test('the diet and the profile choose the recipes', () {
    for (final r in dishesOf(run(diet: DietStyle.vegan))) {
      expect(r.dish.facts!.labels, contains(FoodLabel.vegan), reason: r.name);
    }
    final noFish = DietChecker(
      const DietProfile(allergies: {Allergen.fish, Allergen.crustaceans}),
    );
    for (final r in dishesOf(run(checker: noFish))) {
      expect(
        r.dish.facts!.contains.intersection({
          DietTrait.fish,
          DietTrait.crustacean,
        }),
        isEmpty,
        reason: r.name,
      );
    }
  });

  test('without recipes it plans foods as before', () {
    expect(dishesOf(run(useRecipes: false)), isEmpty);
  });
}
