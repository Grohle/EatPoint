import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_catalogue_screen.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/macro_fit_sheet.dart';

import '../../planner/planner_test_support.dart';

class _Repo extends Fake implements RecipeRepository {
  final saved = <RecipeEntity>[];

  @override
  Future<void> saveRecipe(RecipeEntity recipe) async => saved.add(recipe);

  @override
  List<RecipeEntity> getAllRecipes() => saved;
}

void main() {
  late FoodDatabase db;
  late _Repo repo;

  setUpAll(() {
    final manifest =
        jsonDecode(File('data/food_db/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    db = FoodDatabase.parseGzip(
      File('data/food_db/${manifest['file']}').readAsBytesSync(),
    );
  });

  setUp(() {
    FoodDatabase.setInstance(db);
    repo = _Repo();
    locator.registerSingleton<RecipeRepository>(repo);
    locator.registerSingleton<SaveRecipeUseCase>(
      SaveRecipeUseCase(repo, ComputeRecipeNutritionUseCase()),
    );
  });

  tearDown(() async {
    FoodDatabase.setInstance(null);
    await locator.reset();
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(localizedApp(home));
    await tester.pumpAndSettle();
  }

  testWidgets('lists the cookbook, searches and filters it', (tester) async {
    await pump(tester, const RecipeCatalogueScreen());
    expect(find.text('Cookbook'), findsOneWidget);
    // Quickest first.
    expect(
      find.text('Greek yogurt with mango, oats and walnuts'),
      findsOneWidget,
    );

    final search = find.descendant(
      of: bySemanticsId('recipe-catalogue-search'),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, 'tomato');
    await tester.pumpAndSettle();
    expect(find.text('Shakshuka (eggs in tomato sauce)'), findsOneWidget);

    await tester.tap(bySemanticsId('recipe-filter-vegan'));
    await tester.pumpAndSettle();
    expect(find.text('Shakshuka (eggs in tomato sauce)'), findsNothing);

    await tester.enterText(search, 'lentil');
    await tester.pumpAndSettle();
    expect(find.text('Red lentil dal with coconut'), findsOneWidget);
    expect(find.text('Vegetable and chickpea couscous'), findsNothing);
  });

  testWidgets('without the database it says where to get it', (tester) async {
    FoodDatabase.setInstance(null);
    await pump(tester, const RecipeCatalogueScreen());
    expect(bySemanticsId('recipe-catalogue-get-db'), findsOneWidget);
  });

  testWidgets('a recipe shows its time, servings, points and method, and '
      'saves as mine for the servings chosen', (tester) async {
    final shakshuka = db.recipeByCode('eatpoint-recipe:shakshuka')!;
    await pump(tester, CatalogueRecipeScreen(recipe: shakshuka));

    expect(bySemanticsId('recipe-time-meter'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget);
    expect(find.text('Prep 5 min · Cooking 15 min'), findsOneWidget);
    expect(find.text('Per serving'), findsOneWidget);
    expect(find.text('Method'), findsOneWidget);
    expect(find.text(shakshuka.stepsEn.first), findsOneWidget);
    expect(find.text('Cumin'), findsOneWidget);
    expect(find.text('to taste'), findsWidgets);
    expect(find.text('240 g'), findsOneWidget); // the eggs, for 2

    await tester.tap(bySemanticsId('catalogue-servings-plus'));
    await tester.pumpAndSettle();
    expect(find.text('360 g'), findsOneWidget); // for 3

    await tester.tap(bySemanticsId('catalogue-save'));
    await tester.pumpAndSettle();
    final mine = repo.saved.single;
    expect(mine.id, isNotEmpty);
    expect(mine.servingsCount, 3);
    expect(mine.sourceCode, 'eatpoint-recipe:shakshuka');
    expect(mine.steps, shakshuka.stepsEn);
    expect(mine.prepMinutes, 5);
    expect(mine.description, 'To taste: Cumin, Paprika, Salt.');
    expect(mine.tags, containsAll(['Breakfast', 'Vegetarian']));
    expect(find.text('Saved in your recipes'), findsOneWidget);
    expect(find.text('In my recipes'), findsOneWidget);
    expect(find.text('Save another copy'), findsOneWidget);
  });

  testWidgets('swaps an ingredient, takes one out and changes an amount, '
      'then saves the changed recipe as mine', (tester) async {
    final recipe = db.recipeByCode('eatpoint-recipe:pollo-ajillo')!;
    await pump(tester, CatalogueRecipeScreen(recipe: recipe));
    final before = tester.widget<Text>(find.textContaining(' pts · ')).data!;

    // Chicken → firm tofu, from the recipe's own suggestions.
    await tester.tap(bySemanticsId('catalogue-ingredient-0'));
    await tester.pumpAndSettle();
    expect(find.text('Change Chicken breast'), findsOneWidget);
    expect(find.text('Use instead'), findsOneWidget);
    await tester.tap(bySemanticsId('swap-option-e:235'));
    await tester.pumpAndSettle();
    expect(find.text('Firm tofu'), findsOneWidget);
    expect(find.text('instead of Chicken breast'), findsOneWidget);
    expect(find.byKey(const ValueKey('catalogue-changed')), findsOneWidget);
    expect(
      tester.widget<Text>(find.textContaining(' pts · ')).data,
      isNot(before),
    );

    // Garlic out.
    await tester.tap(bySemanticsId('catalogue-ingredient-1'));
    await tester.pumpAndSettle();
    await tester.tap(bySemanticsId('swap-remove'));
    await tester.pumpAndSettle();
    expect(find.text('taken out'), findsOneWidget);

    // Less oil, any food searched: 10 g.
    await tester.tap(bySemanticsId('catalogue-ingredient-2'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: bySemanticsId('swap-grams'),
        matching: find.byType(TextField),
      ),
      '10',
    );
    await tester.tap(bySemanticsId('swap-keep-amount'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: bySemanticsId('catalogue-ingredient-2'),
        matching: find.text('10 g'),
      ),
      findsOneWidget,
    );

    await tester.tap(bySemanticsId('catalogue-save'));
    await tester.pumpAndSettle();
    final mine = repo.saved.single;
    final names = mine.ingredients.map((i) => i.snapshotMeal.name).toList();
    expect(names, contains('Firm tofu'));
    expect(names, isNot(contains('Chicken breast')));
    expect(names, isNot(contains('Garlic')));
    expect(
      mine.ingredients
          .firstWhere((i) => i.snapshotMeal.name == 'Olive oil')
          .convertedAmountG,
      10,
    );
    expect(mine.ingredients.first.convertedAmountG, 400);
    expect(
      mine.description,
      startsWith(
        'Changes: Chicken breast → Firm tofu (400 g), without Garlic, '
        'Olive oil 10 g.',
      ),
    );
    expect(mine.steps, recipe.stepsEn);
    expect(mine.sourceCode, recipe.code);
    // No longer the original's diet: only the meals as tags.
    expect(mine.tags, ['Lunch', 'Dinner']);

    // Back to the original.
    await tester.tap(bySemanticsId('catalogue-restore'));
    await tester.pumpAndSettle();
    expect(find.text('Chicken breast'), findsOneWidget);
    expect(find.text('Firm tofu'), findsNothing);
    expect(tester.widget<Text>(find.textContaining(' pts · ')).data, before);
  });

  testWidgets('any food of the database can replace an ingredient', (
    tester,
  ) async {
    final recipe = db.recipeByCode('eatpoint-recipe:pollo-ajillo')!;
    await pump(tester, CatalogueRecipeScreen(recipe: recipe));
    await tester.tap(bySemanticsId('catalogue-ingredient-0'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: bySemanticsId('swap-search'),
        matching: find.byType(TextField),
      ),
      'turkey breast',
    );
    await tester.pumpAndSettle();
    final option = find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          (w.properties.identifier?.startsWith('swap-option-u:') ?? false),
    );
    expect(option, findsWidgets);
    await tester.tap(option.first);
    await tester.pumpAndSettle();
    expect(find.text('instead of Chicken breast'), findsOneWidget);
  });

  testWidgets('fits a serving to my meal and saves the fitted amounts', (
    tester,
  ) async {
    const lunch = MacroPoints(carbs: 3, protein: 3, fat: 1.5);
    MacroFitSheet.debugPeople = [
      MacroFitPerson(
        name: '',
        slots: MealSlot.builtIn(),
        budgets: const {'lunch': lunch},
      ),
    ];
    addTearDown(() => MacroFitSheet.debugPeople = null);
    final recipe = db.recipeByCode('eatpoint-recipe:pasta-pesto-pollo')!;
    await pump(tester, CatalogueRecipeScreen(recipe: recipe));

    MacroPoints serving(RecipeEntity r) {
      var total = MacroPoints.zero;
      for (final i in r.ingredients) {
        total += i.snapshotMeal.nutriments.macroPointsFor(i.convertedAmountG);
      }
      return MacroPoints(
        carbs: total.carbs / r.servingsCount!,
        protein: total.protein / r.servingsCount!,
        fat: total.fat / r.servingsCount!,
      );
    }

    double gap(MacroPoints a) =>
        (a.carbs - lunch.carbs).abs() +
        (a.protein - lunch.protein).abs() +
        (a.fat - lunch.fat).abs();

    await tester.tap(bySemanticsId('catalogue-save'));
    await tester.pumpAndSettle();
    final asWritten = serving(repo.saved.single);
    repo.saved.clear();

    await tester.ensureVisible(bySemanticsId('catalogue-fit'));
    await tester.tap(bySemanticsId('catalogue-fit'));
    await tester.pumpAndSettle();
    // Only me: no one to choose between.
    expect(bySemanticsId('fit-person-0'), findsNothing);
    await tester.tap(bySemanticsId('fit-slot-lunch'));
    await tester.pumpAndSettle();
    expect(find.text('Amounts fitted to Lunch'), findsOneWidget);
    expect(find.byKey(const ValueKey('catalogue-changed')), findsOneWidget);

    await tester.tap(bySemanticsId('catalogue-save'));
    await tester.pumpAndSettle();
    final fitted = serving(repo.saved.last);
    expect(gap(fitted), lessThan(gap(asWritten) * 0.5));
    expect(fitted.total, closeTo(lunch.total, lunch.total * 0.15));
    expect(repo.saved.last.description, startsWith('Changes: '));
  });
}
