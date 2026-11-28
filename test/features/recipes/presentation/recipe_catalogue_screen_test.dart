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
}
