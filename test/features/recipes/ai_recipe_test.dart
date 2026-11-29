import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/label_scan/data/remote_nutrition_extractor.dart';
import 'package:opennutritracker/features/menu_import/data/menu_food_matcher.dart';
import 'package:opennutritracker/features/menu_import/data/remote_menu_extractor.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_menu.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_recipe.dart';
import 'package:opennutritracker/features/recipes/domain/ai_recipe.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/ai_recipe_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/macro_fit_sheet.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:opennutritracker/generated/l10n.dart';

import '../planner/planner_test_support.dart';

class _NoCredentials extends Fake implements AiCredentialStorage {}

/// Answers every recipe request with [answer], recording the briefs.
class _FakeExtractor extends RemoteMenuExtractor {
  final String answer;
  final ideas = <String>[];

  _FakeExtractor(this.answer) : super(http.Client(), _NoCredentials());

  @override
  Future<ImportedRecipe> recipeFromIdea(String idea, String language) async {
    ideas.add('$language: $idea');
    return RemoteMenuExtractor.parseRecipe(answer);
  }
}

/// Finds tomato and chickpeas in the database, nothing for saffron.
class _FakeMatcher extends MenuFoodMatcher {
  @override
  Future<MatchedFood> match(ImportedFood food) async {
    if (food.name.contains('Azafrán')) {
      return MatchedFood(food, null, MatchOrigin.none);
    }
    final origin = food.name.contains('Tomate')
        ? MatchOrigin.mine
        : MatchOrigin.database;
    return MatchedFood(
      food,
      plannerMeal(
        origin == MatchOrigin.mine ? 'Mis tomates' : 'Garbanzos, cocidos',
      ),
      origin,
    );
  }
}

const _answer = '''Here it is:
{"name": "Garbanzos al azafrán", "description": "Un guiso exprés.",
 "servings": 2, "prep_minutes": 5, "cook_minutes": 15, "rest_minutes": 0,
 "tags": ["Cena", "Vegana"],
 "ingredients": [
   {"name": "Garbanzos cocidos", "grams": 400, "kcal100": 139, "carbs100": 16, "protein100": 7, "fat100": 3},
   {"name": "Tomate triturado", "grams": "200", "kcal100": 32, "carbs100": 5, "protein100": 1.6, "fat100": 0.3},
   {"name": "Azafrán", "grams": 0.2},
   {"name": "", "grams": 10},
   {"name": "Agua", "grams": -5}
 ],
 "to_taste": ["Sal", "Comino"],
 "steps": ["Sofríe el tomate.", "Añade los garbanzos y el azafrán.", ""]}
Enjoy!''';

void main() {
  group('parseRecipe', () {
    test('reads the recipe and drops values that cannot be right', () {
      final r = RemoteMenuExtractor.parseRecipe(_answer);
      expect(r.name, 'Garbanzos al azafrán');
      expect(r.servings, 2);
      expect(r.prepMinutes, 5);
      expect(r.cookMinutes, 15);
      expect(r.tags, ['Cena', 'Vegana']);
      expect(r.ingredients.map((i) => i.name), [
        'Garbanzos cocidos',
        'Tomate triturado',
        'Azafrán',
        'Agua',
      ]);
      expect(r.ingredients[1].amount, 200);
      expect(r.ingredients[0].per100?.kcal, 139);
      expect(r.ingredients[3].amount, isNull); // negative grams
      expect(r.toTaste, ['Sal', 'Comino']);
      expect(r.steps, [
        'Sofríe el tomate.',
        'Añade los garbanzos y el azafrán.',
      ]);
    });

    test('an answer without a name or ingredients is refused', () {
      expect(
        () =>
            RemoteMenuExtractor.parseRecipe('{"name": "X", "ingredients": []}'),
        throwsA(isA<RemoteExtractionException>()),
      );
      expect(
        () => RemoteMenuExtractor.parseRecipe('no json here'),
        throwsA(isA<RemoteExtractionException>()),
      );
    });

    test('the prompts ask for the language and the whole recipe', () {
      expect(
        RemoteMenuExtractor.recipePrompt('Spanish'),
        contains('in Spanish'),
      );
      expect(RemoteMenuExtractor.recipeIdeaPrompt('Spanish'), contains('IDEA'));
      expect(RemoteMenuExtractor.recipePrompt('Spanish'), contains('"steps"'));
    });
  });

  group('draft', () {
    test('keeps steps, times and servings; uses the recipe names; leaves '
        'out what was not found', () async {
      final recipe = RemoteMenuExtractor.parseRecipe(_answer);
      final matcher = _FakeMatcher();
      final matches = [
        for (final f in recipe.ingredients) await matcher.match(f),
      ];
      final draft = AiRecipe.draft(
        recipe,
        matches,
        toTasteLabel: (items) => 'Al gusto: $items.',
      );
      expect(draft.id, isEmpty);
      expect(draft.name, 'Garbanzos al azafrán');
      expect(draft.servingsCount, 2);
      expect(draft.prepMinutes, 5);
      expect(draft.cookMinutes, 15);
      expect(draft.steps, hasLength(2));
      expect(draft.tags, ['Cena', 'Vegana']);
      expect(draft.description, 'Un guiso exprés. Al gusto: Sal, Comino.');
      // Saffron not found; water had no grams.
      expect(draft.ingredients.map((i) => i.snapshotMeal.name), [
        'Garbanzos cocidos', // database food, the recipe's word
        'Mis tomates', // the user's own food keeps its name
      ]);
      expect(draft.totalWeightG, 600);
    });
  });

  test('pageText keeps a page recipe and drops the page around it', () {
    const html = '''<html><head><style>p{color:red}</style>
<script type="application/ld+json">{"@type":"Recipe","name":"Tortilla"}</script>
<script>track()</script></head><body><h1>Tortilla</h1><p>4 huevos&nbsp;y 3 patatas</p>
<ul><li>Pela las patatas</li><li>Fríelas</li></ul></body></html>''';
    final text = AiRecipe.pageText(html);
    expect(text, contains('"@type":"Recipe"'));
    expect(text, contains('4 huevos y 3 patatas'));
    expect(text, contains('Pela las patatas\nFríelas'));
    expect(text, isNot(contains('track()')));
    expect(text, isNot(contains('color:red')));
    expect(AiRecipe.languageName('es'), 'Spanish');
  });

  testWidgets('writes a recipe from an idea, shows what was found and opens '
      'it in the editor', (tester) async {
    final extractor = _FakeExtractor(_answer);
    RecipeEntity? opened;
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.supportedLocales,
        home: AiRecipeScreen(extractor: extractor, matcher: _FakeMatcher()),
        onGenerateRoute: (settings) {
          if (settings.name == NavigationOptions.recipeBuilderRoute) {
            opened = (settings.arguments as RecipeBuilderArguments).existing;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('editor')),
            );
          }
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Idea'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: bySemanticsId('ai-recipe-idea'),
        matching: find.byType(TextField),
      ),
      'guiso rápido de garbanzos',
    );
    await tester.tap(bySemanticsId('ai-recipe-wish-vegan'));
    await tester.pumpAndSettle();
    await tester.tap(bySemanticsId('ai-recipe-create'));
    await tester.pumpAndSettle();
    expect(find.text('¿Enviar a tu proveedor de IA?'), findsOneWidget);
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(
      extractor.ideas.single,
      'Spanish: guiso rápido de garbanzos For 2 servings. Vegan.',
    );
    expect(find.text('Garbanzos al azafrán'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget);
    // Chickpeas, and water (found, but with no amount).
    expect(find.text('Base de datos · Garbanzos, cocidos'), findsNWidgets(2));
    expect(find.text('Tus alimentos · Mis tomates'), findsOneWidget);
    expect(find.text('No encontrado'), findsOneWidget);
    expect(
      find.text('No se encontraron 2 ingredientes: añádelos en el editor.'),
      findsOneWidget,
    );

    await tester.tap(bySemanticsId('ai-recipe-review'));
    await tester.pumpAndSettle();
    expect(find.text('editor'), findsOneWidget);
    expect(opened!.steps, hasLength(2));
    expect(opened!.ingredients, hasLength(2));
  });

  testWidgets('on review, amounts can be changed and fitted to a household '
      "member's meal", (tester) async {
    final slots = MealSlot.builtIn();
    MacroFitSheet.debugPeople = [
      MacroFitPerson(
        name: '',
        slots: slots,
        budgets: const {'lunch': MacroPoints(carbs: 2, protein: 1, fat: 1)},
      ),
      MacroFitPerson(
        memberId: 'leo',
        name: 'Leo',
        slots: slots,
        budgets: const {
          'lunch': MacroPoints(carbs: 3, protein: 1.5, fat: 1.2),
          'dinner': MacroPoints(carbs: 2, protein: 1, fat: 1),
        },
      ),
    ];
    addTearDown(() => MacroFitSheet.debugPeople = null);
    RecipeEntity? opened;
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.supportedLocales,
        home: AiRecipeScreen(
          extractor: _FakeExtractor(_answer),
          matcher: _FakeMatcher(),
        ),
        onGenerateRoute: (settings) {
          if (settings.name == NavigationOptions.recipeBuilderRoute) {
            opened = (settings.arguments as RecipeBuilderArguments).existing;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('editor')),
            );
          }
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Idea'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: bySemanticsId('ai-recipe-idea'),
        matching: find.byType(TextField),
      ),
      'garbanzos',
    );
    await tester.pumpAndSettle();
    await tester.tap(bySemanticsId('ai-recipe-create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    String serving() => tester
        .widget<Text>(find.byKey(const ValueKey('ai-recipe-serving')))
        .data!;
    expect(
      find.text('Toca un alimento para cambiar su cantidad.'),
      findsOneWidget,
    );
    expect(find.text('400 g'), findsOneWidget);
    final asWritten = serving();

    // Fewer chickpeas, by hand.
    await tester.tap(bySemanticsId('ai-recipe-row-0'));
    await tester.pumpAndSettle();
    expect(find.text('Cantidad de Garbanzos cocidos'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: bySemanticsId('ai-recipe-amount-field'),
        matching: find.byType(TextField),
      ),
      '250',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('250 g'), findsOneWidget);
    expect(find.text('400 g'), findsNothing);
    expect(serving(), isNot(asWritten));

    // Then fitted to Leo's lunch.
    await tester.tap(bySemanticsId('ai-recipe-fit'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustar una ración a…'), findsOneWidget);
    await tester.tap(bySemanticsId('fit-person-1'));
    await tester.pumpAndSettle();
    expect(bySemanticsId('fit-slot-dinner'), findsOneWidget);
    expect(bySemanticsId('fit-slot-breakfast'), findsNothing); // no budget
    await tester.tap(bySemanticsId('fit-slot-lunch'));
    await tester.pumpAndSettle();
    expect(find.text('Cantidades ajustadas a Almuerzo · Leo'), findsOneWidget);
    expect(serving(), startsWith('Una ración: '));
    expect(serving(), endsWith(' de 5,7 pts'));

    await tester.tap(bySemanticsId('ai-recipe-review'));
    await tester.pumpAndSettle();
    final grams = opened!.ingredients.map((i) => i.convertedAmountG).toList();
    expect(grams[0], isNot(250));
    // One serving of the fitted dish brings Leo's lunch, near enough.
    final points =
        opened!.ingredients.fold<double>(
          0,
          (sum, i) =>
              sum +
              i.snapshotMeal.nutriments
                  .macroPointsFor(i.convertedAmountG)
                  .total,
        ) /
        opened!.servingsCount!;
    expect(points, closeTo(5.7, 0.6));
  });

  test(
    'the matcher finds what the AI names, as the database names it',
    () async {
      FoodKnowledge.setInstance(
        FoodKnowledge.parse(File(FoodKnowledge.assetPath).readAsStringSync()),
      );
      final manifest =
          jsonDecode(File('data/food_db/manifest.json').readAsStringSync())
              as Map<String, dynamic>;
      FoodDatabase.setInstance(
        FoodDatabase.parseGzip(
          File('data/food_db/${manifest['file']}').readAsBytesSync(),
        ),
      );
      addTearDown(() => FoodDatabase.setInstance(null));
      final matcher = MenuFoodMatcher(
        searchDatabases: false,
        languageCode: 'es',
      );
      Future<String?> found(String name) async =>
          (await matcher.match(ImportedFood(name: name))).meal?.name;
      expect(await found('Ajo'), 'Ajo, crudo'); // "Ajo" of "Ajo, crudo"
      expect(await found('Queso feta'), 'Queso, feta'); // not any cheese
      expect(await found('Salsa de soja baja en sal'), 'Salsa de soja');
      expect(await found('Leche de coco'), startsWith('Leche de coco'));
      expect(await found('Cebolla'), 'Cebolla');
    },
  );
}
