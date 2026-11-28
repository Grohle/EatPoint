import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';

/// EatPoint: turns a recipe of the downloadable database into the user's
/// own recipe, and into the foods the shopping list needs.
class CatalogueRecipe {
  const CatalogueRecipe._();

  /// The weighed ingredients of [recipe] for [servings] servings (its own
  /// count when null), as meals named the way the recipe names them.
  static List<RecipeIngredientEntity> ingredients(
    DbRecipe recipe,
    FoodDatabase db,
    String languageCode, {
    int? servings,
  }) {
    final factor = (servings ?? recipe.servings) / recipe.servings;
    return [
      for (final i in recipe.ingredients)
        if (!i.toTaste)
          if (db.byId(i.foodId) case final food?)
            RecipeIngredientEntity(
              snapshotMeal: food.toMealEntity(
                languageCode,
                displayName: i.name(languageCode),
              ),
              amount: _round(i.grams * factor),
              unit: food.liquid ? 'ml' : 'g',
              convertedAmountG: _round(i.grams * factor),
            ),
    ];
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
  }) {
    final list = ingredients(recipe, db, languageCode, servings: servings);
    final computed = ComputeRecipeNutritionUseCase().compute(list);
    final toTaste = [
      for (final i in recipe.ingredients)
        if (i.toTaste) i.name(languageCode),
    ];
    final at = now ?? DateTime.now();
    return RecipeEntity(
      id: '',
      name: recipe.name(languageCode),
      description: toTaste.isEmpty || toTasteLabel == null
          ? null
          : toTasteLabel(toTaste.join(', ')),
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
