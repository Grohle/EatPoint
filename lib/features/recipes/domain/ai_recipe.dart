import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/features/menu_import/data/menu_food_matcher.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_recipe.dart';

/// EatPoint: turns a recipe the AI read or wrote, with its ingredients
/// matched to foods, into a draft for the recipe editor.
class AiRecipe {
  const AiRecipe._();

  /// The language the AI answers in, by app language code.
  static String languageName(String code) => switch (code) {
    'es' => 'Spanish',
    'fr' => 'French',
    'de' => 'German',
    'it' => 'Italian',
    'pt' => 'Portuguese',
    'nl' => 'Dutch',
    _ => 'English',
  };

  /// A new recipe (no id yet) from [recipe] and the food each ingredient
  /// matched, in the same order. Ingredients without a food or grams are
  /// left out; the editor shows what is in. [toTasteLabel] builds the
  /// description line of what goes in to taste.
  /// [grams], when given, replaces each ingredient's amount (same order as
  /// [matches]; null keeps the one read).
  static RecipeEntity draft(
    ImportedRecipe recipe,
    List<MatchedFood> matches, {
    String Function(String items)? toTasteLabel,
    DateTime? now,
    List<double?>? grams,
  }) {
    final ingredients = <RecipeIngredientEntity>[];
    for (var index = 0; index < matches.length; index++) {
      final m = matches[index];
      final meal = m.meal;
      final grams0 =
          (grams != null && index < grams.length ? grams[index] : null) ??
          m.source.amount;
      final grams1 = grams0;
      if (meal == null || grams1 == null || grams1 <= 0) continue;
      // The recipe's own word for it ("Tomate"), unless it is one of the
      // user's foods, which keeps its name.
      final named = m.origin == MatchOrigin.mine
          ? meal
          : meal.withName(m.source.name);
      final rounded = (grams1 * 10).roundToDouble() / 10;
      ingredients.add(
        RecipeIngredientEntity(
          snapshotMeal: named,
          amount: rounded,
          unit: named.isLiquid ? 'ml' : 'g',
          convertedAmountG: rounded,
        ),
      );
    }
    final computed = ComputeRecipeNutritionUseCase().compute(ingredients);
    final at = now ?? DateTime.now();
    final description = [
      ?recipe.description,
      if (recipe.toTaste.isNotEmpty && toTasteLabel != null)
        toTasteLabel(recipe.toTaste.join(', ')),
    ].join(' ');
    return RecipeEntity(
      id: '',
      name: recipe.name,
      description: description.isEmpty ? null : description,
      ingredients: ingredients,
      totalWeightG: computed.totalWeightG,
      aggregatedNutrimentsPer100: computed.perHundredG,
      createdAt: at,
      updatedAt: at,
      servingsCount: recipe.servings,
      tags: recipe.tags,
      steps: recipe.steps,
      prepMinutes: recipe.prepMinutes,
      cookMinutes: recipe.cookMinutes,
    );
  }

  /// The readable text of a web page, for the AI to read a recipe from:
  /// scripts, styles and tags out, a recipe's structured data kept.
  static String pageText(String html, {int maxLength = 15000}) {
    // Recipe sites describe the recipe as JSON-LD; it is the best part.
    final jsonLd =
        RegExp(
              r'<script[^>]*application/ld\+json[^>]*>([\s\S]*?)</script>',
              caseSensitive: false,
            )
            .allMatches(html)
            .map((m) => m.group(1)!.trim())
            .where((j) => j.contains('Recipe'));
    var text = html
        .replaceAll(
          RegExp(
            r'<(script|style|noscript|svg)[\s\S]*?</\1>',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(
          RegExp(r'<br\s*/?>|</p>|</li>|</h\d>', caseSensitive: false),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\s*\n\s*'), '\n')
        .trim();
    final all = [...jsonLd, text].join('\n\n');
    return all.length > maxLength ? all.substring(0, maxLength) : all;
  }
}
