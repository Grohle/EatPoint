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
    MenuDishSource source = MenuDishSource.recipes,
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
      source: source,
    ),
  );

  List<GenRecipe> dishesOf(GeneratedMenu g) => [
    for (final d in g.menu.days)
      for (final m in d.meals)
        for (final f in m.foods) ?byName[f.name],
  ];

  /// Every food of each day by name (a recipe's ingredients, a plate's
  /// foods), oil aside.
  List<Set<String>> foodsByDay(GeneratedMenu g) => [
    for (final d in g.menu.days)
      {
        for (final m in d.meals)
          for (final f in m.foods)
            for (final n in byName[f.name]?.ingredientNames ?? [f.name])
              if (!n.startsWith('Aceite de oliva')) n,
      },
  ];

  int consecutiveRepeats(GeneratedMenu g) {
    final days = foodsByDay(g);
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

  test('foods come back as far apart as the plan allows', () {
    for (final source in MenuDishSource.values) {
      for (final efficient in [false, true]) {
        var total = 0;
        for (final seed in [1, 2, 3, 4]) {
          total += consecutiveRepeats(
            run(seed: seed, efficient: efficient, source: source),
          );
        }
        // Some 20 foods a day: about one shared by two days running.
        expect(
          total / 4,
          lessThan(14),
          reason: '${source.name} efficient: $efficient',
        );
      }
    }
  });

  test('the efficient basket buys fewer different foods, no dish twice', () {
    for (final source in MenuDishSource.values) {
      var normal = 0, efficient = 0;
      for (final seed in [1, 2, 3, 4]) {
        int distinct(GeneratedMenu g) =>
            {...foodsByDay(g).expand((d) => d)}.length;
        normal += distinct(run(seed: seed, source: source));
        final e = run(seed: seed, efficient: true, source: source);
        efficient += distinct(e);
        final names = dishesOf(e).map((r) => r.name).toList();
        expect(names.toSet().length, names.length, reason: 'no dish twice');
      }
      expect(efficient, lessThan(normal * 0.96), reason: source.name);
    }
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
    expect(dishesOf(run(source: MenuDishSource.foods)), isEmpty);
  });

  /// Every food of the plan by name (a recipe's ingredients, a plate's
  /// foods), oil aside, and how many times it comes up.
  Map<String, int> foodUses(GeneratedMenu g) {
    final uses = <String, int>{};
    for (final d in g.menu.days) {
      for (final m in d.meals) {
        for (final f in m.foods) {
          for (final n in byName[f.name]?.ingredientNames ?? [f.name]) {
            if (n.startsWith('Aceite de oliva')) continue;
            uses[n] = (uses[n] ?? 0) + 1;
          }
        }
      }
    }
    return uses;
  }

  test('recipes only: every meal a recipe, none twice', () {
    for (final efficient in [false, true]) {
      for (final seed in [1, 2]) {
        final g = run(
          seed: seed,
          efficient: efficient,
          source: MenuDishSource.recipes,
        );
        for (final d in g.menu.days) {
          for (final m in d.meals) {
            expect(
              byName[m.foods.first.name],
              isNotNull,
              reason: '${m.label} ${m.foods.first.name}',
            );
          }
        }
        final names = dishesOf(g).map((r) => r.name).toList();
        expect(names.toSet().length, names.length);
        // Four meals a day for two weeks.
        expect(names.length, 14 * 4);
      }
    }
  });

  test('both: about half of lunches and dinners are recipes', () {
    final g = run(source: MenuDishSource.both);
    var mains = 0, recipeMains = 0, recipeBreakfasts = 0;
    for (final d in g.menu.days) {
      for (final m in d.meals) {
        final isRecipe = byName[m.foods.first.name] != null;
        if (m.label == 'lunch' || m.label == 'dinner') {
          mains++;
          if (isRecipe) recipeMains++;
        }
        if (m.label == 'breakfast' && isRecipe) recipeBreakfasts++;
      }
    }
    expect(recipeMains / mains, inInclusiveRange(0.4, 0.6));
    expect(recipeBreakfasts, 7);
    final names = dishesOf(g).map((r) => r.name).toList();
    expect(names.toSet().length, names.length);
  });

  test('no food comes up too often, in any mode, efficient or not', () {
    for (final source in MenuDishSource.values) {
      for (final efficient in [false, true]) {
        for (final seed in [1, 2, 3]) {
          final uses = foodUses(
            run(seed: seed, efficient: efficient, source: source),
          );
          final top = uses.entries.reduce((a, b) => a.value >= b.value ? a : b);
          // At most about four or five days a week out of fourteen.
          expect(
            top.value,
            lessThanOrEqualTo(10),
            reason: '${source.name} efficient: $efficient seed $seed: $top',
          );
        }
      }
    }
  });

  test('recipes only does not fill the week with eggs', () {
    var eggs = 0;
    for (final seed in [1, 2, 3, 4]) {
      eggs +=
          foodUses(run(seed: seed, source: MenuDishSource.recipes))['Huevos'] ??
          0;
    }
    // Eggs at most every other day, on average.
    expect(eggs / 4, lessThanOrEqualTo(8));
  });
}
