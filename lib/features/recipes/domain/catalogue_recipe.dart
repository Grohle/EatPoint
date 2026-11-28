import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';

/// EatPoint: what the user changed in one ingredient of a cookbook recipe:
/// another food in its place (and its grams for the recipe's own
/// servings), or nothing at all.
class IngredientChange {
  /// The food in its place; null when the ingredient was taken out.
  final MealEntity? meal;

  /// Its name in the recipe ("Tofu firme").
  final String name;

  /// Grams for the recipe's own number of servings.
  final double grams;

  const IngredientChange.swap(MealEntity this.meal, this.name, this.grams);

  const IngredientChange.removed(this.name) : meal = null, grams = 0;

  bool get removed => meal == null;
}

/// EatPoint: turns a recipe of the downloadable database into the user's
/// own recipe, and into the foods the shopping list needs.
class CatalogueRecipe {
  const CatalogueRecipe._();

  /// The weighed ingredients of [recipe] for [servings] servings (its own
  /// count when null), as meals named the way the recipe names them.
  /// [changes], by ingredient index, put other foods in place of some
  /// ingredients or take them out.
  static List<RecipeIngredientEntity> ingredients(
    DbRecipe recipe,
    FoodDatabase db,
    String languageCode, {
    int? servings,
    Map<int, IngredientChange> changes = const {},
  }) {
    final factor = (servings ?? recipe.servings) / recipe.servings;
    final list = <RecipeIngredientEntity>[];
    for (var index = 0; index < recipe.ingredients.length; index++) {
      final i = recipe.ingredients[index];
      final change = changes[index];
      if (change != null) {
        final meal = change.meal;
        if (meal == null || change.grams <= 0) continue;
        final grams = _round(change.grams * factor);
        list.add(
          RecipeIngredientEntity(
            snapshotMeal: meal.withName(change.name),
            amount: grams,
            unit: meal.isLiquid ? 'ml' : 'g',
            convertedAmountG: grams,
          ),
        );
        continue;
      }
      if (i.toTaste) continue;
      final food = db.byId(i.foodId);
      if (food == null) continue;
      list.add(
        RecipeIngredientEntity(
          snapshotMeal: food.toMealEntity(
            languageCode,
            displayName: i.name(languageCode),
          ),
          amount: _round(i.grams * factor),
          unit: food.liquid ? 'ml' : 'g',
          convertedAmountG: _round(i.grams * factor),
        ),
      );
    }
    return list;
  }

  /// "Pechuga de pollo → Tofu firme (200 g)", "Cebolla 50 g" when only
  /// the amount changed, or [without] of the name for one taken out.
  static List<String> describeChanges(
    DbRecipe recipe,
    Map<int, IngredientChange> changes,
    String languageCode,
    String Function(String name) without,
  ) {
    final out = <String>[];
    final indexes = changes.keys.toList()..sort();
    for (final index in indexes) {
      if (index >= recipe.ingredients.length) continue;
      final change = changes[index]!;
      final original = recipe.ingredients[index].name(languageCode);
      final grams = '${change.grams.round()} g';
      out.add(
        change.removed
            ? without(original)
            : change.name == original
            ? '$original $grams'
            : '$original → ${change.name} ($grams)',
      );
    }
    return out;
  }

  /// The dish as a meal to log: the recipe's own when nothing changed,
  /// else one with the changed values (a serving is still a [servings]th).
  static MealEntity mealFor(
    DbRecipe recipe,
    FoodDatabase db,
    String languageCode, {
    Map<int, IngredientChange> changes = const {},
  }) {
    if (changes.isEmpty) return recipe.toMealEntity(languageCode);
    final computed = ComputeRecipeNutritionUseCase().compute(
      ingredients(recipe, db, languageCode, changes: changes),
    );
    final serving = computed.totalWeightG / recipe.servings;
    return MealEntity(
      code: 'eatpoint-recipe-changed:${recipe.slug}',
      name: recipe.name(languageCode),
      brands: null,
      url: null,
      mealQuantity: computed.totalWeightG.toString(),
      mealUnit: 'g',
      servingQuantity: serving,
      servingUnit: 'g',
      servingSize: '${serving.round()} g',
      nutriments: computed.perHundredG,
      source: MealSourceEntity.custom,
    );
  }

  /// The user's own copy of [recipe], ready for the recipe editor: it has
  /// no id yet, so saving it creates a new recipe. [toTasteLabel] builds
  /// the description line listing what goes in to taste, and [tags] are
  /// the recipe's tags in the user's language.
  static RecipeEntity toRecipeEntity(
    DbRecipe recipe,
    FoodDatabase db,
    String languageCode, {
    int? servings,
    String Function(String items)? toTasteLabel,
    List<String> tags = const [],
    DateTime? now,
    Map<int, IngredientChange> changes = const {},
    String Function(String items)? changesLabel,
    String Function(String name)? without,
  }) {
    final list = ingredients(
      recipe,
      db,
      languageCode,
      servings: servings,
      changes: changes,
    );
    final computed = ComputeRecipeNutritionUseCase().compute(list);
    final toTaste = [
      for (var index = 0; index < recipe.ingredients.length; index++)
        if (recipe.ingredients[index].toTaste && changes[index] == null)
          recipe.ingredients[index].name(languageCode),
    ];
    final changed = changesLabel == null || changes.isEmpty
        ? null
        : changesLabel(
            describeChanges(
              recipe,
              changes,
              languageCode,
              without ?? (n) => '-$n',
            ).join(', '),
          );
    final notes = [
      ?changed,
      if (toTaste.isNotEmpty && toTasteLabel != null)
        toTasteLabel(toTaste.join(', ')),
    ];
    final at = now ?? DateTime.now();
    return RecipeEntity(
      id: '',
      name: recipe.name(languageCode),
      description: notes.isEmpty ? null : notes.join(' '),
      ingredients: list,
      totalWeightG: computed.totalWeightG,
      aggregatedNutrimentsPer100: computed.perHundredG,
      createdAt: at,
      updatedAt: at,
      servingsCount: servings ?? recipe.servings,
      tags: tags,
      steps: recipe.steps(languageCode),
      prepMinutes: recipe.prepMinutes,
      cookMinutes: recipe.cookMinutes,
      sourceCode: recipe.code,
    );
  }

  /// What the shopping list buys for [dishGrams] of [recipe].
  static List<({MealEntity meal, double grams})> forShopping(
    DbRecipe recipe,
    FoodDatabase db,
    double dishGrams,
    String languageCode,
  ) {
    if (recipe.totalGrams <= 0 || dishGrams <= 0) return const [];
    final factor = dishGrams / recipe.totalGrams;
    return [
      for (final i in recipe.ingredients)
        if (!i.toTaste)
          if (db.byId(i.foodId) case final food?)
            (
              meal: food.toMealEntity(
                languageCode,
                displayName: i.name(languageCode),
              ),
              grams: i.grams * factor,
            ),
    ];
  }

  static double _round(double grams) => (grams * 10).roundToDouble() / 10;
}
