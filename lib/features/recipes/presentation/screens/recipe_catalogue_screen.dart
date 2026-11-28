import 'package:flutter/material.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/food_db/presentation/food_db_screen.dart';
import 'package:opennutritracker/features/food_knowledge/domain/portion_formatter.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';
import 'package:opennutritracker/features/points/presentation/points_format.dart';
import 'package:opennutritracker/features/diet_profile/presentation/diet_warning.dart';
import 'package:opennutritracker/features/recipes/domain/catalogue_recipe.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_detail_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/recipe_time_meter.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// The filters of the cookbook.
enum RecipeFilter {
  quick,
  vegan,
  vegetarian,
  breakfast,
  lunch,
  dinner,
  snack,
  dessert,
}

/// EatPoint's cookbook: the recipes of the downloadable food database, to
/// search, filter, open, cook, log and save as the user's own.
class RecipeCatalogueView extends StatefulWidget {
  /// Opens a recipe; the app opens [CatalogueRecipeScreen].
  final void Function(DbRecipe recipe)? onOpen;

  const RecipeCatalogueView({super.key, this.onOpen});

  @override
  State<RecipeCatalogueView> createState() => _RecipeCatalogueViewState();
}

class _RecipeCatalogueViewState extends State<RecipeCatalogueView> {
  final _search = TextEditingController();
  final Set<RecipeFilter> _filters = {};
  Set<String> _saved = const {};

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _loadSaved() {
    if (!locator.isRegistered<RecipeRepository>()) return;
    setState(() {
      _saved = {
        for (final r in locator<RecipeRepository>().getAllRecipes())
          ?r.sourceCode,
      };
    });
  }

  bool _matches(DbRecipe r, RecipeFilter f) => switch (f) {
    RecipeFilter.quick => r.activeMinutes <= RecipeTimeMeter.quickMinutes,
    RecipeFilter.vegan => r.vegan,
    RecipeFilter.vegetarian => r.vegetarian,
    RecipeFilter.breakfast => r.meals.contains('breakfast'),
    RecipeFilter.lunch => r.meals.contains('lunch'),
    RecipeFilter.dinner => r.meals.contains('dinner'),
    RecipeFilter.snack => r.meals.contains('snack'),
    RecipeFilter.dessert => r.meals.contains('dessert'),
  };

  static String filterLabel(S s, RecipeFilter f) => switch (f) {
    RecipeFilter.quick => s.recipeFilterQuick,
    RecipeFilter.vegan => s.recipeFilterVegan,
    RecipeFilter.vegetarian => s.recipeFilterVegetarian,
    RecipeFilter.breakfast => s.breakfastLabel,
    RecipeFilter.lunch => s.lunchLabel,
    RecipeFilter.dinner => s.dinnerLabel,
    RecipeFilter.snack => s.snackLabel,
    RecipeFilter.dessert => s.recipeFilterDessert,
  };

  Future<void> _open(DbRecipe recipe) async {
    if (widget.onOpen != null) {
      widget.onOpen!(recipe);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CatalogueRecipeScreen(recipe: recipe)),
    );
    if (mounted) _loadSaved();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final db = FoodDatabase.instance;
    if (db == null || db.recipes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Dimens.spacing32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: Dimens.spacing16),
              Text(
                s.recipeCatalogueNeedsDb,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: Dimens.spacing16),
              Semantics(
                identifier: 'recipe-catalogue-get-db',
                child: FilledButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FoodDbScreen()),
                    );
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.download_outlined),
                  label: Text(s.foodDbTitle),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final lang = Localizations.localeOf(context).languageCode;
    final recipes = [
      for (final r in db.searchRecipes(_search.text, languageCode: lang))
        if (_filters.every((f) => _matches(r, f))) r,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing12,
            Dimens.spacing16,
            Dimens.spacing4,
          ),
          child: Semantics(
            identifier: 'recipe-catalogue-search',
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: s.recipeCatalogueSearchHint,
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
            children: [
              for (final f in RecipeFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: Dimens.spacing8),
                  child: Semantics(
                    identifier: 'recipe-filter-${f.name}',
                    child: FilterChip(
                      label: Text(filterLabel(s, f)),
                      selected: _filters.contains(f),
                      onSelected: (on) => setState(
                        () => on ? _filters.add(f) : _filters.remove(f),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: recipes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Dimens.spacing32),
                    child: Text(
                      s.recipeCatalogueNoMatch,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Semantics(
                  identifier: 'recipe-catalogue-list',
                  container: true,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      Dimens.spacing16,
                      Dimens.spacing4,
                      Dimens.spacing16,
                      Dimens.spacing32,
                    ),
                    itemCount: recipes.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: Dimens.spacing8),
                    itemBuilder: (context, i) => _RecipeCard(
                      recipe: recipes[i],
                      saved: _saved.contains(recipes[i].code),
                      onTap: () => _open(recipes[i]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _RecipeCard extends StatelessWidget {
  final DbRecipe recipe;
  final bool saved;
  final VoidCallback onTap;

  const _RecipeCard({
    required this.recipe,
    required this.saved,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final format = PointsFormat.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final lang = Localizations.localeOf(context).languageCode;
    final meal = recipe.toMealEntity(lang);
    final points = meal.nutriments.macroPointsFor(recipe.servingGrams);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: Dimens.borderRadiusL,
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        borderRadius: Dimens.borderRadiusL,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Dimens.spacing12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      recipe.name(lang),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  if (recipe.vegan)
                    Tooltip(
                      message: s.recipeFilterVegan,
                      child: Icon(
                        Icons.eco,
                        size: 18,
                        color: Colors.green.shade600,
                      ),
                    )
                  else if (recipe.vegetarian)
                    Tooltip(
                      message: s.recipeFilterVegetarian,
                      child: Icon(
                        Icons.eco_outlined,
                        size: 18,
                        color: Colors.green.shade600,
                      ),
                    ),
                  DietBadge(recipe.name(lang), code: recipe.code),
                  if (saved)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Tooltip(
                        message: s.recipeCatalogueSaved,
                        child: Icon(
                          Icons.bookmark_added,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Dimens.spacing8),
              Wrap(
                spacing: Dimens.spacing12,
                runSpacing: Dimens.spacing4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  RecipeTimeMeter(
                    prepMinutes: recipe.prepMinutes,
                    cookMinutes: recipe.cookMinutes,
                    compact: true,
                  ),
                  Text(
                    s.recipePointsPerServing(format.points(points.total)),
                    style: theme.textTheme.bodySmall,
                  ),
                  _MacroDots(points: points, palette: palette),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroDots extends StatelessWidget {
  final MacroPoints points;
  final AppPalette palette;

  const _MacroDots({required this.points, required this.palette});

  @override
  Widget build(BuildContext context) {
    final format = PointsFormat.of(context);
    Widget dot(Color c, double v) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 3),
          Text(format.points(v), style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (points.carbs >= 0.05) dot(palette.carbsColor, points.carbs),
        if (points.protein >= 0.05) dot(palette.proteinColor, points.protein),
        if (points.fat >= 0.05) dot(palette.fatColor, points.fat),
      ],
    );
  }
}

/// A standalone page with the cookbook.
class RecipeCatalogueScreen extends StatelessWidget {
  const RecipeCatalogueScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(S.of(context).recipeCatalogueTitle)),
    body: const RecipeCatalogueView(),
  );
}

/// One recipe of the cookbook: time, servings, points, ingredients and
/// method, with ways to log it, save it as the user's own, or change it
/// first and save the changed copy.
class CatalogueRecipeScreen extends StatefulWidget {
  final DbRecipe recipe;

  const CatalogueRecipeScreen({super.key, required this.recipe});

  @override
  State<CatalogueRecipeScreen> createState() => _CatalogueRecipeScreenState();
}

class _CatalogueRecipeScreenState extends State<CatalogueRecipeScreen> {
  late int _servings = widget.recipe.servings;
  String? _savedId;

  DbRecipe get _recipe => widget.recipe;

  @override
  void initState() {
    super.initState();
    _findSaved();
  }

  void _findSaved() {
    if (!locator.isRegistered<RecipeRepository>()) return;
    for (final r in locator<RecipeRepository>().getAllRecipes()) {
      if (r.sourceCode == _recipe.code) {
        _savedId = r.id;
        return;
      }
    }
    _savedId = null;
  }

  double get _factor => _servings / _recipe.servings;

  List<String> _tags(S s) => [
    for (final m in _recipe.meals)
      switch (m) {
        'breakfast' => s.breakfastLabel,
        'lunch' => s.lunchLabel,
        'dinner' => s.dinnerLabel,
        'snack' => s.snackLabel,
        _ => s.recipeFilterDessert,
      },
    if (_recipe.vegan)
      s.recipeFilterVegan
    else if (_recipe.vegetarian)
      s.recipeFilterVegetarian,
  ];

  Future<void> _save() async {
    final db = FoodDatabase.instance;
    if (db == null) return;
    final s = S.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final draft = CatalogueRecipe.toRecipeEntity(
      _recipe,
      db,
      lang,
      servings: _servings,
      toTasteLabel: s.recipeToTasteLine,
      tags: _tags(s),
    );
    final saved = await locator<SaveRecipeUseCase>().save(
      draft.copyWith(id: IdGenerator.getUniqueID()),
    );
    if (!mounted) return;
    setState(() => _savedId = saved.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.recipeCatalogueSavedMessage),
        action: SnackBarAction(
          label: s.recipeCatalogueOpenSaved,
          onPressed: _openSaved,
        ),
      ),
    );
  }

  Future<void> _openSaved() async {
    final id = _savedId;
    if (id == null) return;
    await Navigator.of(context).pushNamed(
      NavigationOptions.recipeDetailRoute,
      arguments: RecipeDetailArguments(recipeId: id),
    );
    if (mounted) setState(_findSaved);
  }

  Future<void> _edit() async {
    final db = FoodDatabase.instance;
    if (db == null) return;
    final s = S.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final draft = CatalogueRecipe.toRecipeEntity(
      _recipe,
      db,
      lang,
      servings: _servings,
      toTasteLabel: s.recipeToTasteLine,
      tags: _tags(s),
    );
    await Navigator.of(context).pushNamed(
      NavigationOptions.recipeBuilderRoute,
      arguments: RecipeBuilderArguments(existing: draft),
    );
    if (mounted) setState(_findSaved);
  }

  Future<void> _log() async {
    final s = S.of(context);
    final type = await showModalBottomSheet<IntakeTypeEntity>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (type, label) in [
              (IntakeTypeEntity.breakfast, s.breakfastLabel),
              (IntakeTypeEntity.lunch, s.lunchLabel),
              (IntakeTypeEntity.dinner, s.dinnerLabel),
              (IntakeTypeEntity.snack, s.snackLabel),
            ])
              ListTile(
                leading: Icon(type.getIconData()),
                title: Text(label),
                onTap: () => Navigator.pop(ctx, type),
              ),
          ],
        ),
      ),
    );
    if (type == null || !mounted) return;
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!mounted) return;
    final lang = Localizations.localeOf(context).languageCode;
    Navigator.of(context).pushNamed(
      NavigationOptions.mealDetailRoute,
      arguments: MealDetailScreenArguments(
        _recipe.toMealEntity(lang),
        type,
        DateTime.now(),
        config.usesImperialFoodUnits,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final format = PointsFormat.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final lang = Localizations.localeOf(context).languageCode;
    final meal = _recipe.toMealEntity(lang);
    final points = meal.nutriments.macroPointsFor(_recipe.servingGrams);
    final fibre = meal.nutriments.fibrePointsFor(_recipe.servingGrams);
    final kcal = (_recipe.kcal * _recipe.servingGrams / 100).round();
    final header = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _recipe.name(lang),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Dimens.spacing16),
        children: [
          Wrap(
            spacing: Dimens.spacing8,
            runSpacing: Dimens.spacing4,
            children: [
              for (final tag in _tags(s))
                Chip(label: Text(tag), visualDensity: VisualDensity.compact),
              if (_savedId != null)
                ActionChip(
                  avatar: const Icon(Icons.bookmark_added, size: 18),
                  label: Text(s.recipeCatalogueSaved),
                  onPressed: _openSaved,
                ),
            ],
          ),
          const SizedBox(height: Dimens.spacing12),
          RecipeTimeMeter(
            prepMinutes: _recipe.prepMinutes,
            cookMinutes: _recipe.cookMinutes,
            restMinutes: _recipe.restMinutes,
          ),
          const SizedBox(height: Dimens.spacing16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(Dimens.spacing12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.recipePerServingTitle,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: Dimens.spacing4),
                  Text(
                    '${format.points(points.total)} ${s.pointsShort} · $kcal ${s.kcalLabel}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: Dimens.spacing4),
                  Wrap(
                    spacing: Dimens.spacing8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _MacroDots(points: points, palette: palette),
                      if (fibre >= 0.05)
                        Text(
                          s.recipeFibrePoints(format.points(fibre)),
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Dimens.spacing24),
          Row(
            children: [
              Expanded(child: Text(s.recipeIngredientsLabel, style: header)),
              Text(s.recipeServingsShort, style: theme.textTheme.bodyMedium),
              Semantics(
                identifier: 'catalogue-servings-minus',
                child: IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _servings > 1
                      ? () => setState(() => _servings--)
                      : null,
                ),
              ),
              Text('$_servings', style: theme.textTheme.titleMedium),
              Semantics(
                identifier: 'catalogue-servings-plus',
                child: IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _servings < 20
                      ? () => setState(() => _servings++)
                      : null,
                ),
              ),
            ],
          ),
          for (final i in _recipe.ingredients) _ingredientRow(context, i),
          const SizedBox(height: Dimens.spacing24),
          Text(s.recipeStepsLabel, style: header),
          const SizedBox(height: Dimens.spacing12),
          RecipeStepsList(steps: _recipe.steps(lang)),
          const SizedBox(height: Dimens.spacing16),
          Semantics(
            identifier: 'catalogue-log',
            child: FilledButton.icon(
              onPressed: _log,
              icon: const Icon(Icons.add_rounded),
              label: Text(s.recipeLogCtaLabel),
            ),
          ),
          const SizedBox(height: Dimens.spacing8),
          Semantics(
            identifier: 'catalogue-save',
            child: OutlinedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(
                _savedId == null
                    ? s.recipeCatalogueSave
                    : s.recipeCatalogueSaveAgain,
              ),
            ),
          ),
          const SizedBox(height: Dimens.spacing8),
          Semantics(
            identifier: 'catalogue-edit',
            child: OutlinedButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
              label: Text(s.recipeCatalogueEdit),
            ),
          ),
          const SizedBox(height: Dimens.spacing32),
        ],
      ),
    );
  }

  Widget _ingredientRow(BuildContext context, DbRecipeIngredient i) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final format = PointsFormat.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final name = i.name(lang);
    final food = FoodDatabase.instance?.byId(i.foodId);
    final grams = i.grams * _factor;
    final unit = food?.liquid == true ? 'ml' : 'g';
    final portion = i.toTaste
        ? null
        : PortionFormatter.forFood(name, grams, code: food?.code)?.label(lang);
    final amount = i.toTaste
        ? s.recipeToTaste
        : '${format.grams(grams.roundToDouble())} $unit';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            i.toTaste ? Icons.spa_outlined : Icons.circle,
            size: i.toTaste ? 16 : 8,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: Dimens.spacing12),
          Expanded(child: Text(name, style: theme.textTheme.bodyLarge)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: theme.textTheme.bodyMedium),
              if (portion != null)
                Text(
                  '≈ $portion',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
