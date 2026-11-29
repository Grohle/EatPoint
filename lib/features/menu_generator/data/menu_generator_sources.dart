import 'package:logging/logging.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_checker.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_profile.dart';
import 'package:opennutritracker/features/diet_profile/domain/food_facts.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/menu_generator/domain/menu_generator.dart';
import 'package:opennutritracker/features/menu_import/data/menu_food_matcher.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_menu.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';

/// The foods the on-phone generator chooses from: the user's own (what
/// they logged, their recipes and custom foods) and EatPoint's food list.
class MenuGeneratorPool {
  MenuGeneratorPool._();

  static final _log = Logger('MenuGeneratorPool');

  static Future<List<GenFood>> build(
    FoodKnowledge knowledge,
    String languageCode,
  ) async {
    final own = <String, MealEntity>{};
    void add(MealEntity meal) {
      final key = MenuFoodMatcher.key(meal.name ?? '');
      if (key.isEmpty) return;
      final n = meal.nutriments;
      if ((n.energyKcal100 ?? 0) <= 0) return;
      own.putIfAbsent(key, () => meal);
    }

    try {
      if (locator.isRegistered<GetIntakeUsecase>()) {
        for (final i in await locator<GetIntakeUsecase>().getRecentIntake()) {
          add(i.meal);
        }
      }
    } catch (e) {
      _log.fine('Recent foods unavailable: $e');
    }
    try {
      if (locator.isRegistered<RecipeDataSource>()) {
        for (final dbo in locator<RecipeDataSource>().getAllRecipes()) {
          add(RecipeEntity.fromDBO(dbo).toMealEntity());
        }
      }
    } catch (e) {
      _log.fine('Recipes unavailable: $e');
    }
    try {
      if (locator.isRegistered<CustomMealDataSource>()) {
        for (final dbo in locator<CustomMealDataSource>().getAllCustomMeals()) {
          add(MealEntity.fromMealDBO(dbo));
        }
      }
    } catch (e) {
      _log.fine('Custom foods unavailable: $e');
    }
    final ownKeys = own.keys.toSet();
    return [
      for (final meal in own.values)
        GenFood.of(meal, knowledge: knowledge, own: true),
      for (final food in knowledge.foods)
        if (!ownKeys.contains(MenuFoodMatcher.key(food.name(languageCode))))
          GenFood.of(food.toMealEntity(languageCode), knowledge: knowledge),
    ];
  }

  /// EatPoint: the recipes the generator can plan as whole meals: the
  /// user's own and the cookbook's of the food database.
  static List<GenRecipe> recipes(
    FoodKnowledge knowledge,
    String languageCode, {
    FoodDatabase? database,
    List<RecipeEntity>? own,
  }) {
    final out = <GenRecipe>[];
    final names = <String>{};
    List<RecipeEntity> mine = own ?? const [];
    if (own == null) {
      try {
        if (locator.isRegistered<RecipeDataSource>()) {
          mine = [
            for (final dbo in locator<RecipeDataSource>().getAllRecipes())
              RecipeEntity.fromDBO(dbo),
          ];
        }
      } catch (e) {
        _log.fine('Recipes unavailable: $e');
      }
    }
    for (final r in mine) {
      final recipe = _ownRecipe(r, knowledge);
      if (recipe != null && names.add(MenuFoodMatcher.key(recipe.name))) {
        out.add(recipe);
      }
    }
    for (final r
        in (database ?? FoodDatabase.instance)?.recipes ?? const <DbRecipe>[]) {
      final recipe = _cookbookRecipe(r, languageCode);
      if (names.add(MenuFoodMatcher.key(recipe.name))) out.add(recipe);
    }
    return out;
  }

  static String _key(String name) => FoodKnowledge.fold(name);

  static GenRecipe _cookbookRecipe(DbRecipe r, String languageCode) {
    final weighed = [
      for (final i in r.ingredients)
        if (!i.toTaste) i,
    ];
    bool staple(DbRecipeIngredient i) =>
        GenRecipe.staple.hasMatch(_key(i.nameEs ?? '')) ||
        GenRecipe.staple.hasMatch(_key(i.nameEn ?? ''));
    return GenRecipe(
      dish: GenFood(
        meal: r.toMealEntity(languageCode),
        tags: const {'recipe'},
        facts: r.facts ?? FoodFacts(labels: r.labels),
        ingredientText: [
          for (final i in r.ingredients) i.name(languageCode),
        ].join(', '),
      ),
      ingredients: {
        for (final i in weighed)
          if (!staple(i)) i.foodId ?? _key(i.name(languageCode)),
      },
      ingredientNames: [
        for (final i in weighed)
          if (!staple(i)) i.name(languageCode),
      ],
      kind: GenRecipe.kindOf([
        for (final i in weighed)
          ('${i.nameEs ?? ''} ${i.nameEn ?? ''}', i.grams / r.servings),
      ]),
      meals: r.meals,
    );
  }

  static GenRecipe? _ownRecipe(RecipeEntity r, FoodKnowledge knowledge) {
    if (r.ingredients.isEmpty || r.totalWeightG <= 0) return null;
    final servings = (r.servingsCount ?? 1) <= 0 ? 1 : r.servingsCount!;
    final parts = [
      for (final i in r.ingredients)
        (
          food: GenFood.of(i.snapshotMeal, knowledge: knowledge),
          grams: i.convertedAmountG,
        ),
    ];
    bool all(DietStyle diet) =>
        parts.every((p) => MenuGenerator.allowedFor(p.food, diet));
    final kind = GenRecipe.kindOf([
      for (final p in parts) (p.food.name, p.grams / servings),
    ]);
    final tags = r.tags.map(_key).join(' ');
    final breakfast = RegExp(r'desayuno|breakfast').hasMatch(tags);
    return GenRecipe(
      dish: GenFood(
        meal: r.toMealEntity(),
        tags: const {'recipe'},
        own: true,
        facts: FoodFacts(
          contains: {if (!all(DietStyle.pescatarian)) DietTrait.meat},
          labels: {
            if (all(DietStyle.vegan)) FoodLabel.vegan,
            if (all(DietStyle.vegetarian)) FoodLabel.vegetarian,
          },
        ),
        ingredientText: [for (final p in parts) p.food.name].join(', '),
      ),
      ingredients: {
        for (final p in parts)
          if (!GenRecipe.staple.hasMatch(_key(p.food.name))) _key(p.food.name),
      },
      ingredientNames: [
        for (final p in parts)
          if (!GenRecipe.staple.hasMatch(_key(p.food.name))) p.food.name,
      ],
      kind: kind,
      meals: {
        if (breakfast) 'breakfast',
        if (!breakfast && kind != null) ...{'lunch', 'dinner'},
      },
    );
  }

  /// The user's own dish names, most recent first, for the AI brief.
  static List<String> ownNames(List<GenFood> pool, {int limit = 30}) => [
    for (final f in pool.where((f) => f.own).take(limit)) f.name,
  ];
}

/// Matches the generated menu's foods to the very foods the generator
/// chose (so "Leche sin lactosa" keeps its name), and anything else the
/// usual way.
class GeneratedFoodMatcher extends MenuFoodMatcher {
  final Map<String, GenFood> foods;

  GeneratedFoodMatcher(this.foods, {super.languageCode, super.searchDatabases});

  @override
  Future<MatchedFood> match(ImportedFood food) async {
    final generated = foods[food.name];
    if (generated != null) {
      return MatchedFood(
        food,
        generated.meal,
        generated.own ? MatchOrigin.mine : MatchOrigin.database,
      );
    }
    return super.match(food);
  }
}

/// The instructions for the AI version of the generator: the days, each
/// meal's points, the user's diet and the healthy-eating guides the
/// on-phone version follows.
class MenuGeneratorBrief {
  MenuGeneratorBrief._();

  static String build({
    required List<DateTime> days,
    required List<MealSlot> slots,
    required String Function(MealSlot) nameOf,
    required Map<String, MacroPoints> budgets,
    required DietProfile profile,
    required String languageCode,
    List<String> ownDishes = const [],
    Map<String, List<String>> fixed = const {},
    MenuDishSource source = MenuDishSource.both,
  }) {
    String date(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    String pts(double v) => v.toStringAsFixed(1);
    final lines = <String>[
      'Days: ${days.map(date).join(', ')}.',
      'Write the food names in '
          '${languageCode == 'es' ? 'Spanish' : 'English'}.',
      'Meals of each day, with a budget in points (1 point = 100 kcal from '
          'that macronutrient); size the amounts to fit it:',
      for (final slot in slots)
        if (budgets[slot.id] case final b?)
          '- "${nameOf(slot)}" (${slot.baseType.name}): about '
              '${(b.total * PointsCalc.kcalPerPoint).round()} kcal; '
              'carbs ${pts(b.carbs)}, protein ${pts(b.protein)}, '
              'fat ${pts(b.fat)} points.',
      // EatPoint: foods the user always has in a meal.
      for (final slot in slots)
        if (fixed[slot.id] case final foods? when foods.isNotEmpty)
          'Always include in "${nameOf(slot)}" every day: '
              '${foods.join(', ')} (count them in its budget).',
      'Diet: ${profile.diet.name}.',
      if (profile.religion != ReligiousDiet.none)
        'Religious diet: ${profile.religion.name}'
            '${switch (profile.religion) {
              ReligiousDiet.halal => ' (no pork, alcohol or gelatine)',
              ReligiousDiet.kosher => ' (no pork, shellfish or molluscs; never meat and dairy in the same meal)',
              ReligiousDiet.hindu => ' (no beef)',
              ReligiousDiet.none => '',
            }}.',
      if (profile.allergies.isNotEmpty)
        'ALLERGIES (must never appear, not even as an ingredient of a dish): '
            '${profile.allergies.map((a) => a.name).join(', ')}.'
            '${profile.allergies.contains(Allergen.gluten) ? ' For gluten, certified gluten-free versions are fine; name them "gluten-free".' : ''}',
      if (profile.intolerances.contains(Intolerance.lactose))
        'Lactose intolerance: use lactose-free milk, yogurt and fresh '
            'cheese and say so in the name; aged cheese is fine.',
      if (profile.intolerances.contains(Intolerance.gluten))
        'Gluten intolerance: use gluten-free bread, pasta and cereals and '
            'say so in the name.',
      if (profile.dislikes.isNotEmpty)
        'Never use: ${profile.dislikes.join(', ')}.',
      if (profile.likes.isNotEmpty)
        'The person likes: ${profile.likes.join(', ')}. Include them where '
            'they fit, a few times a week, without repeating on consecutive '
            'days.',
      if (ownDishes.isNotEmpty)
        'Dishes and foods the person often eats (reuse some, by these '
            'names): ${ownDishes.join('; ')}.',
      // EatPoint: recipes, foods or both.
      switch (source) {
        MenuDishSource.recipes =>
          'Make every meal a named recipe (a dish with its name in "dish"), '
              'lunches, dinners, breakfasts and snacks alike; no recipe twice.',
        MenuDishSource.foods =>
          'No recipes: build every meal as a simple plate of separate '
              'foods (a protein, a starch, vegetables), without a dish name.',
        MenuDishSource.both =>
          'Mix named recipes and simple plates of separate foods, about '
              'half and half at lunch and dinner; no recipe twice.',
      },
      'Guides: oily fish twice a week and white fish once (when the diet '
          'allows), pulses three times, eggs two or three times, red meat '
          'at most once, little processed meat and no sweets; vegetables at '
          'lunch and dinner, fruit every day, mostly wholegrain cereals, '
          'olive oil as the fat; do not repeat a main protein on '
          'consecutive meals; simple home cooking.',
    ];
    return lines.join('\n');
  }
}
