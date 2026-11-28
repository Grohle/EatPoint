import 'package:opennutritracker/features/menu_import/domain/imported_menu.dart';

/// EatPoint: one recipe read (or written) by the AI, before its
/// ingredients are matched to foods and it opens in the recipe editor.
class ImportedRecipe {
  final String name;
  final String? description;
  final int? servings;
  final int? prepMinutes;
  final int? cookMinutes;
  final int? restMinutes;
  final List<String> tags;

  /// The weighed ingredients; their grams are for the whole recipe.
  final List<ImportedFood> ingredients;

  /// What goes in to taste (salt, spices), not weighed.
  final List<String> toTaste;

  /// The method, one step per entry.
  final List<String> steps;

  const ImportedRecipe({
    required this.name,
    this.description,
    this.servings,
    this.prepMinutes,
    this.cookMinutes,
    this.restMinutes,
    this.tags = const [],
    this.ingredients = const [],
    this.toTaste = const [],
    this.steps = const [],
  });
}
