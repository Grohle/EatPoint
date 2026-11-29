import 'dart:math' as math;

import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_checker.dart';
import 'package:opennutritracker/features/diet_profile/domain/food_facts.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_menu.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';

/// What the user eats, for the generator.
enum DietStyle { omnivore, pescatarian, vegetarian, vegan }

/// The part a food plays in a meal.
enum GenRole { protein, starch, legume, veg, fruit, dairy, fat, nuts, grain }

/// The kind of protein a main meal is built around, rotated over the week.
enum ProteinKind {
  oilyFish,
  whiteFish,
  legume,
  egg,
  poultry,
  redMeat,
  pork,
  tofu,
}

/// A food the generator can use: one of the user's own or one of
/// EatPoint's core foods.
class GenFood {
  final MealEntity meal;
  final Set<String> tags;
  final String? conceptId;

  /// One of the user's foods (logged, saved or a recipe).
  final bool own;

  /// EatPoint: for a whole dish, what it contains and claims (read
  /// instead of its tags for the diet), and its ingredients' names (for
  /// the user's exclusions and dislikes).
  final FoodFacts? facts;
  final String ingredientText;

  const GenFood({
    required this.meal,
    required this.tags,
    this.conceptId,
    this.own = false,
    this.facts,
    this.ingredientText = '',
  });

  /// The name and, for a dish, its ingredients: what a diet check reads.
  String get checkText =>
      ingredientText.isEmpty ? name : '$name ($ingredientText)';

  String get name => meal.name ?? '';

  /// The same food under another name (its free-from version).
  GenFood renamed(String newName) => newName == name
      ? this
      : GenFood(
          meal: meal.withName(newName),
          tags: tags,
          conceptId: conceptId,
          own: own,
          facts: facts,
          ingredientText: ingredientText,
        );

  bool has(String tag) => tags.contains(tag);

  /// Builds a [GenFood] for [meal], reading its kind from the catalogue,
  /// or from its macros when the catalogue does not know it.
  static GenFood of(
    MealEntity meal, {
    required FoodKnowledge knowledge,
    bool own = false,
  }) {
    final core = knowledge.matchFood(meal.name ?? '');
    final concept = core == null
        ? knowledge.match(meal.name ?? '')
        : knowledge.conceptById(core.conceptId);
    final tags = <String>{...?concept?.tags, if (core != null) ...core.tags};
    if (concept == null) tags.addAll(_tagsFromMacros(meal));
    return GenFood(meal: meal, tags: tags, conceptId: concept?.id, own: own);
  }

  static Set<String> _tagsFromMacros(MealEntity meal) {
    final profile = meal.nutriments.pointsProfile;
    final kcal = meal.nutriments.energyKcal100 ?? 0;
    if (profile == null) return const {};
    if (profile.proteinShare >= 0.45) return {'protein'};
    if (profile.fatShare >= 0.7) return {'fat'};
    if (kcal < 60 && profile.carbShare >= 0.5) return {'veg'};
    if (profile.carbShare >= 0.6 && kcal >= 120) return {'carb'};
    return const {};
  }
}

/// EatPoint: a recipe the generator can plan as a whole meal: the dish,
/// the ingredients it shares with other dishes (staples like oil, garlic,
/// salt or spices left out), the protein it is built around and the
/// meals it suits.
class GenRecipe {
  final GenFood dish;

  /// Keys of its ingredients, to spread them over the days.
  final Set<String> ingredients;

  /// Its ingredients' names, so the day's other meals don't repeat them.
  final List<String> ingredientNames;
  final ProteinKind? kind;

  /// breakfast, lunch, dinner, snack, dessert.
  final Set<String> meals;

  const GenRecipe({
    required this.dish,
    required this.ingredients,
    this.ingredientNames = const [],
    this.kind,
    this.meals = const {},
  });

  String get name => dish.name;
  bool get own => dish.own;

  /// Staples every kitchen has: not counted as repeats.
  static final staple = RegExp(
    r'^(aceite|ajo|sal|pimienta|cebolla|onion|agua|vinagre|caldo|especias|comino|'
    r'pimenton|oregano|curry|curcuma|canela|romero|tomillo|laurel|'
    r'perejil|cilantro|eneldo|limon|zumo de limon|lima|zumo de lima|'
    r'oil|olive oil|garlic|salt|pepper|black pepper|water|vinegar|stock|'
    r'broth|lemon|lemon juice|lime|lime juice|parsley|coriander)\b',
  );

  /// The protein [ingredients] (name and grams) are built around: the
  /// heaviest one that is fish, meat, eggs, tofu or pulses.
  static ProteinKind? kindOf(Iterable<(String, double)> ingredients) {
    ProteinKind? best;
    var bestGrams = 0.0;
    for (final (name, grams) in ingredients) {
      final kind = _kindOfName(FoodKnowledge.fold(name));
      if (kind == null) continue;
      // Eggs make the dish only when there are enough of them.
      if (kind == ProteinKind.egg && grams < 100) continue;
      if (grams > bestGrams) {
        best = kind;
        bestGrams = grams;
      }
    }
    return best;
  }

  static ProteinKind? _kindOfName(String n) {
    bool any(String pattern) => RegExp('(^|[^a-z])($pattern)').hasMatch(n);
    if (any(
      'salmon|atun|caballa|sardina|boqueron|anchoa|trucha|bonito|'
      'tuna|mackerel|sardine|anchov|trout',
    )) {
      return ProteinKind.oilyFish;
    }
    if (any(
      'merluza|bacalao|lubina|dorada|gamba|langostino|mejillon|'
      'calamar|sepia|pulpo|rape|pescado|hake|cod|bass|bream|prawn|'
      'shrimp|mussel|squid|fish',
    )) {
      return ProteinKind.whiteFish;
    }
    if (any('pollo|pavo|chicken|turkey')) return ProteinKind.poultry;
    if (any('ternera|vacuno|buey|cordero|beef|lamb|veal')) {
      return ProteinKind.redMeat;
    }
    if (any(
      'cerdo|jamon|chorizo|bacon|beicon|salchicha|morcilla|panceta|'
      'pork|ham|sausage',
    )) {
      return ProteinKind.pork;
    }
    if (any(
      'tofu|tempeh|seitan|soja texturizada|heura|picada vegetal|'
      'tiras vegetales|textured soy|vegan',
    )) {
      return ProteinKind.tofu;
    }
    if (any(
      'garbanzo|lenteja|alubia|judias blancas|frijol|edamame|falafel|'
      'hummus|chickpea|lentil|bean',
    )) {
      return ProteinKind.legume;
    }
    if (any('huevo|egg')) return ProteinKind.egg;
    return null;
  }
}

/// EatPoint: what the meals are planned with.
enum MenuDishSource {
  /// Whole recipes for every meal one fits (lunches, dinners, breakfasts
  /// and snacks); foods only where none does.
  recipes,

  /// Plates put together from foods, no recipes.
  foods,

  /// A mix: about half of the lunches and dinners as recipes, the rest as
  /// plates of foods, and a recipe breakfast every other day.
  both,
}

class MenuGeneratorOptions {
  final List<DateTime> days;
  final DietStyle diet;

  /// Words of foods the user does not want ("cerdo", "pescado", "lactosa").
  final List<String> excluded;

  /// Choose the user's own foods first when they fit.
  final bool preferOwn;
  final int seed;

  /// The user's diet profile: leaves out what it rules out, uses free-from
  /// versions where they exist, and suggests the foods the user likes. Its
  /// diet style wins over [diet].
  final DietChecker? checker;

  /// Language of the free-from names ("sin lactosa", "lactose-free").
  final String languageCode;

  /// EatPoint: an efficient shopping basket. Fewer different products
  /// (the same few vegetables, starches and fruit, one food per kind of
  /// protein; recipes that reuse what was bought, days apart), fish and
  /// meat early in each week and the longer-lasting proteins later. The
  /// week's protein pattern is kept.
  final bool efficient;

  /// EatPoint: every other day's lunch made from the previous dinner's
  /// leftovers (cooked double).
  final bool leftovers;

  /// The other people the menu is also for (their diet style and
  /// profile). Foods all of them can eat come first, so most dishes are
  /// shared; what one of them can't have is swapped for them afterwards.
  final List<MenuCompanion> companions;

  /// The note on a meal made from leftovers ("Leftovers from dinner").
  final String? leftoversLabel;

  /// EatPoint: foods the user always has in a meal (milk at breakfast,
  /// bread every morning), by meal id. They take the place of what the
  /// generator would choose for the same part of the meal, or are added.
  final Map<String, List<FixedFood>> fixed;

  /// EatPoint: recipes (the cookbook's and the user's), foods, or both.
  final MenuDishSource source;

  bool get useRecipes => source != MenuDishSource.foods;

  const MenuGeneratorOptions({
    required this.days,
    this.diet = DietStyle.omnivore,
    this.excluded = const [],
    this.preferOwn = true,
    this.seed = 1,
    this.checker,
    this.languageCode = 'en',
    this.efficient = false,
    this.companions = const [],
    this.leftoversLabel,
    this.fixed = const {},
    this.source = MenuDishSource.both,
    this.leftovers = false,
  });

  DietStyle get effectiveDiet => checker?.profile.diet ?? diet;
}

/// A food the user always has in a meal, and how much of it.
class FixedFood {
  final GenFood food;
  final double grams;

  const FixedFood(this.food, this.grams);
}

/// Someone else the menu is also for.
class MenuCompanion {
  final DietStyle diet;
  final DietChecker? checker;

  const MenuCompanion({this.diet = DietStyle.omnivore, this.checker});

  /// Whether they can eat [f] as it is.
  bool canEat(GenFood f) =>
      MenuGenerator.allowedFor(f, diet) &&
      !(checker?.blocks(f.checkText, conceptId: f.conceptId, facts: f.facts) ??
          false);
}

/// A generated week: the menu (as the importer reads it, so it goes through
/// the same review screen) and the foods it names.
class GeneratedMenu {
  final ImportedMenu menu;

  /// Every food the menu names, by name.
  final Map<String, GenFood> foods;

  const GeneratedMenu(this.menu, this.foods);
}

/// Builds a varied week of menus for the user's meals from their own foods
/// and EatPoint's core foods.
///
/// Main meals rotate their protein over the week to a pattern of general
/// guides (oily fish twice, white fish, pulses three times, eggs, poultry,
/// red meat at most once), adapted to the diet style. Each meal gets its
/// parts (protein, starch, vegetables and oil for a main meal; grain, milk
/// or yogurt and fruit for breakfast; fruit and yogurt or nuts for a snack)
/// with fixed household amounts for vegetables, fruit, oil and nuts. The
/// protein, starch and grain are left without an amount so the review fits
/// them to each meal's points.
class MenuGenerator {
  MenuGenerator._();

  static const vegGrams = 150.0;
  static const saladGrams = 100.0;
  static const oilGrams = 10.0;
  static const breadOilGrams = 5.0;
  static const nutsGrams = 20.0;
  static const milkMl = 250.0;
  static const yogurtGrams = 125.0;

  /// The week's protein pattern for 14 main meals, per diet style.
  static const _pattern = <DietStyle, Map<ProteinKind, int>>{
    DietStyle.omnivore: {
      ProteinKind.oilyFish: 2,
      ProteinKind.whiteFish: 2,
      ProteinKind.legume: 3,
      ProteinKind.egg: 2,
      ProteinKind.poultry: 3,
      ProteinKind.redMeat: 1,
      ProteinKind.pork: 1,
    },
    DietStyle.pescatarian: {
      ProteinKind.oilyFish: 3,
      ProteinKind.whiteFish: 3,
      ProteinKind.legume: 4,
      ProteinKind.egg: 3,
      ProteinKind.tofu: 1,
    },
    DietStyle.vegetarian: {
      ProteinKind.legume: 6,
      ProteinKind.egg: 4,
      ProteinKind.tofu: 4,
    },
    DietStyle.vegan: {ProteinKind.legume: 8, ProteinKind.tofu: 6},
  };

  static GeneratedMenu generate({
    required List<MealSlot> slots,
    required String Function(MealSlot) nameOf,
    required List<GenFood> pool,
    required MenuGeneratorOptions options,
    List<GenRecipe> recipes = const [],
  }) {
    final random = math.Random(options.seed);
    final checker = options.checker;
    // EatPoint: the recipes the diet, the exclusions and the profile allow.
    final dishes = options.useRecipes
        ? [
            for (final r in recipes)
              if (_allowed(r.dish, options) &&
                  !(checker?.blocks(
                        r.dish.checkText,
                        conceptId: r.dish.conceptId,
                        facts: r.dish.facts,
                      ) ??
                      false))
                r,
          ]
        : const <GenRecipe>[];
    final usable = [
      for (final f in pool)
        if (_allowed(f, options) &&
            !(checker?.blocks(f.name, conceptId: f.conceptId) ?? false))
          checker == null
              ? f
              : f.renamed(
                  checker.adaptedName(
                    f.name,
                    options.languageCode,
                    conceptId: f.conceptId,
                  ),
                ),
    ];
    final uses = <String, int>{};
    final named = <String, GenFood>{};
    // EatPoint: the day each food (and each recipe ingredient) was last
    // eaten, to keep repeats as far apart as the plan allows.
    final lastSeen = <String, int>{};
    final ingredientLast = <String, int>{};
    final ingredientUses = <String, int>{};
    final recipeLast = <String, int>{};
    // Efficient basket: the ingredients already bought this week.
    final basket = <String>{};
    // EatPoint: how often each food has come up this week, by name, in
    // recipes and plates alike, so neither brings back what the other
    // already used many times (eggs in a breakfast, a dessert and a main).
    final weekUses = <String, int>{};
    // "Huevo" and "Huevos", "Tomate" and "Tomates": one food.
    String nameKey(String name) {
      final folded = FoodKnowledge.fold(name);
      return folded.length > 4 && folded.endsWith('s')
          ? folded.substring(0, folded.length - 1)
          : folded;
    }

    // Egg main meals still to come this week: breakfasts and snacks count
    // them before choosing eggs again.
    final eggKey = nameKey('huevo');
    var eggMainsLeft = 0;
    void countWeek(String name) =>
        weekUses[nameKey(name)] = (weekUses[nameKey(name)] ?? 0) + 1;
    // A food can come up this often in a week before it weighs against a
    // recipe; the efficient basket reuses what was bought a bit more.
    final weekAllowance = options.efficient ? 4 : 2;

    // Efficient basket: how many different foods each part of the menu
    // uses over a week, and the ones used so far.
    final weeks = math.max(1, (options.days.length / 7).ceil());
    const groupLimits = {
      'veg': 3,
      'starch': 2,
      'fruit': 3,
      'grain': 1,
      'breakfast-drink': 1,
      'breakfast-fat': 2,
      'nuts': 1,
      'filling': 2,
      'snack-dairy': 1,
    };
    final groupFoods = <String, Set<String>>{};
    // The foods of the meal before, not repeated in the next one when
    // another fits.
    var previousMeal = <String>{};
    // EatPoint: the foods of each day so far, so none comes back the same
    // day or the next (oil aside), and the user's fixed foods of the meal
    // being planned.
    final dayFoods = <Set<String>>[];
    var slotFixed = <FixedFood>[];
    final fixedGrams = <String, double>{};
    // The user's fixed foods come every day, so they are always "fresh".
    var checkingFixed = false;
    bool fresh(GenFood f) =>
        checkingFixed ||
        !(dayFoods.isNotEmpty && dayFoods.last.contains(f.name)) &&
            !(dayFoods.length > 1 &&
                dayFoods[dayFoods.length - 2].contains(f.name));

    GenFood? pick(
      bool Function(GenFood) where, {
      bool preferOwn = true,
      String? group,
      bool varied = true,
    }) {
      // The user's own choice for this part of the meal comes first.
      for (final fx in slotFixed) {
        checkingFixed = true;
        final fits = where(fx.food);
        checkingFixed = false;
        if (fits) {
          slotFixed = [...slotFixed]..remove(fx);
          named[fx.food.name] = fx.food;
          fixedGrams[fx.food.name] = fx.grams;
          uses[fx.food.name] = (uses[fx.food.name] ?? 0) + 1;
          return fx.food;
        }
      }
      var candidates = usable.where(where).toList();
      if (candidates.isEmpty) return null;
      // Shared meals: foods everyone at the table can eat first.
      if (options.companions.isNotEmpty) {
        final shared = candidates
            .where((f) => options.companions.every((c) => c.canEat(f)))
            .toList();
        if (shared.isNotEmpty) candidates = shared;
      }
      if (options.efficient && group != null) {
        final used = groupFoods.putIfAbsent(group, () => {});
        final limit = group.startsWith('protein:')
            ? weeks
            : (groupLimits[group] ?? 2) * weeks;
        if (used.length >= limit) {
          final again = candidates.where((f) => used.contains(f.name)).toList();
          // Few products, but not the same one two days running: when every
          // one bought was eaten today or yesterday, one more comes in.
          final againFresh = again.where(fresh).toList();
          final anyFresh = candidates.where(fresh).toList();
          if (againFresh.isNotEmpty) {
            candidates = againFresh;
          } else if (varied && anyFresh.isNotEmpty) {
            candidates = anyFresh;
          } else if (again.isNotEmpty) {
            candidates = again;
          }
        }
        final notBefore = candidates
            .where((f) => !previousMeal.contains(f.name))
            .toList();
        if (notBefore.isNotEmpty) candidates = notBefore;
      }
      // Nothing the same day or the day after, when something else fits.
      if (varied) {
        final notRecent = candidates.where(fresh).toList();
        if (notRecent.isNotEmpty) candidates = notRecent;
      }
      final own = candidates.where((f) => f.own).toList();
      // Foods the user likes come up more often, as long as they are not
      // used more than the others.
      final liked = checker == null
          ? const <GenFood>[]
          : candidates.where((f) => checker.isLiked(f.name)).toList();
      final leastUse = candidates
          .map((f) => uses[f.name] ?? 0)
          .reduce(math.min);
      final likedFresh = liked
          .where((f) => (uses[f.name] ?? 0) <= leastUse + 1)
          .toList();
      final from = likedFresh.isNotEmpty && random.nextDouble() < 0.75
          ? likedFresh
          : options.preferOwn &&
                preferOwn &&
                own.isNotEmpty &&
                random.nextDouble() < 0.7
          ? own
          : candidates;
      // Least used first, then the one eaten longest ago (EatPoint: as far
      // apart as the plan allows), then at random among equals.
      from.shuffle(random);
      from.sort((a, b) {
        final byUse = (uses[a.name] ?? 0).compareTo(uses[b.name] ?? 0);
        if (byUse != 0) return byUse;
        return (lastSeen[a.name] ?? -1000).compareTo(lastSeen[b.name] ?? -1000);
      });
      final chosen = from.first;
      uses[chosen.name] = (uses[chosen.name] ?? 0) + 1;
      countWeek(chosen.name);
      named[chosen.name] = chosen;
      if (group != null) {
        groupFoods.putIfAbsent(group, () => {}).add(chosen.name);
      }
      return chosen;
    }

    /// EatPoint: the recipe that keeps every ingredient furthest from its
    /// last use, never the same dish twice while another fits; with the
    /// efficient basket, ingredients already bought this week (in other
    /// dishes, days apart) count in its favour and new products against.
    GenRecipe? pickRecipe(
      Iterable<GenRecipe> options0,
      int day, {
      bool main = false,
    }) {
      var candidates = options0.toList();
      if (candidates.isEmpty) return null;
      if (options.companions.isNotEmpty) {
        final shared = candidates
            .where((r) => options.companions.every((c) => c.canEat(r.dish)))
            .toList();
        if (shared.isNotEmpty) candidates = shared;
      }
      double score(GenRecipe r) {
        var total = 0.0;
        if (recipeLast[r.name] case final d?) {
          total += 40 + 20 / (1 + day - d);
        }
        for (final k in r.ingredients) {
          if (ingredientLast[k] case final last?) {
            final gap = day - last;
            total += gap <= 0
                ? 10
                : gap == 1
                ? 7
                : 3.0 / gap;
          }
          total += 0.3 * (ingredientUses[k] ?? 0);
          if (options.efficient) {
            if (!basket.contains(k)) {
              total += 1.5;
            } else if ((ingredientLast[k] ?? -100) <= day - 2) {
              total -= 0.5;
            }
          }
        }
        // Each use past the week's allowance weighs more than the last.
        for (final n in r.ingredientNames) {
          final key = nameKey(n);
          final coming = !main && key == eggKey ? eggMainsLeft : 0;
          final over = (weekUses[key] ?? 0) + coming - weekAllowance + 1;
          if (over > 0) total += 3.5 * over * over;
        }
        if (r.own && options.preferOwn) total -= 0.8;
        if (checker != null &&
            (checker.isLiked(r.name) ||
                r.ingredientNames.any(checker.isLiked))) {
          total -= 0.8;
        }
        return total + random.nextDouble() * 0.7;
      }

      final scored = [for (final r in candidates) (r, score(r))]
        ..sort((a, b) => a.$2.compareTo(b.$2));
      final chosen = scored.first.$1;
      recipeLast[chosen.name] = day;
      for (final k in chosen.ingredients) {
        ingredientLast[k] = day;
        ingredientUses[k] = (ingredientUses[k] ?? 0) + 1;
        basket.add(k);
      }
      uses[chosen.name] = (uses[chosen.name] ?? 0) + 1;
      named[chosen.name] = chosen.dish;
      dayFoods.last.addAll(chosen.ingredientNames);
      // Plates of foods see what the recipes used.
      for (final n in chosen.ingredientNames) {
        uses[n] = (uses[n] ?? 0) + 1;
        countWeek(n);
      }
      return chosen;
    }

    ImportedFood food(GenFood f, [double? grams]) {
      final amount = fixedGrams[f.name] ?? grams;
      return ImportedFood(
        name: f.name,
        amount: amount,
        unit: amount == null ? null : (f.meal.isLiquid ? 'ml' : 'g'),
      );
    }

    double portionGrams(GenFood f, double fallback) {
      final concept = FoodKnowledge.instance?.conceptById(f.conceptId ?? '');
      final portion = concept?.mainPortion;
      if (portion == null) return fallback;
      // A piece of fruit; half of a big one (a mango, a slice of melon);
      // small units (strawberries, cherries) by weight.
      if (portion.grams < 40) return fallback;
      return portion.grams > 250 ? portion.grams / 2 : portion.grams;
    }

    // Main meals of the week, in order, and their protein kinds.
    final mainSlots = slots.where(_isMain).toList();
    // Leftover lunches (efficient basket) reuse the previous dinner, so
    // they take no protein of their own from the week's pattern.
    final hasBothMains =
        slots.any((s) => s.baseType == IntakeTypeEntity.lunch) &&
        slots.any((s) => s.baseType == IntakeTypeEntity.dinner);
    bool leftoverDay(int index) =>
        options.leftovers && hasBothMains && index.isOdd;
    final cookedPerDay = [
      for (var i = 0; i < options.days.length; i++)
        mainSlots.length -
            (leftoverDay(i)
                ? mainSlots
                      .where((s) => s.baseType == IntakeTypeEntity.lunch)
                      .length
                : 0),
    ];
    final mainCount = cookedPerDay.fold(0, (a, b) => a + b);
    final kinds = _proteinSchedule(
      _pattern[options.effectiveDiet]!,
      mainCount,
      random,
      available: {
        for (final k in ProteinKind.values)
          if (usable.any((f) => _isProteinKind(f, k))) k,
      },
    );
    final weekCounts = [
      for (var w = 0; w < options.days.length; w += 7)
        cookedPerDay
            .sublist(w, math.min(w + 7, cookedPerDay.length))
            .fold(0, (a, b) => a + b),
    ];
    if (options.efficient) _perishablesFirst(kinds, weekCounts, random);
    // Not the same kind the same day or the next, where another can go:
    // EatPoint, the whole of yesterday counts (two main meals a day look
    // back four).
    final mainsPerDay = mainSlots.isEmpty ? 1 : mainSlots.length;
    _spread(
      kinds,
      weekCounts,
      window: math.max(3, mainsPerDay * 2),
      perishable: options.efficient,
    );
    var mainIndex = 0;
    var snackIndex = 0;
    // Leftovers: the dinner just planned, eaten again at the next lunch.
    List<ImportedFood>? lastDinner;
    var dayIndex = -1;

    final days = <ImportedDay>[];
    for (final date in options.days) {
      dayIndex++;
      if (dayIndex % 7 == 0) {
        basket.clear();
        weekUses.clear();
        final weekMains = weekCounts[dayIndex ~/ 7];
        eggMainsLeft = kinds.isEmpty
            ? 0
            : [
                for (var i = 0; i < weekMains; i++)
                  kinds[(mainIndex + i) % kinds.length],
              ].where((k) => k == ProteinKind.egg).length;
      }
      if (dayFoods.isNotEmpty) {
        for (final name in dayFoods.last) {
          lastSeen[name] = dayIndex - 1;
        }
      }
      dayFoods.add(<String>{});
      final meals = <ImportedMeal>[];
      final hasDinner = slots.any((s) => s.baseType == IntakeTypeEntity.dinner);
      for (final slot in slots) {
        final foods = <ImportedFood>[];
        String? dish;
        slotFixed = [...?options.fixed[slot.id]];
        final leftovers =
            leftoverDay(dayIndex) &&
            slot.baseType == IntakeTypeEntity.lunch &&
            hasDinner &&
            lastDinner != null;
        // EatPoint: lunches and dinners as whole recipes of the protein
        // the week's pattern asks for, and every other day's breakfast.
        GenRecipe? recipe;
        final onlyRecipes = options.source == MenuDishSource.recipes;
        if (!leftovers && dishes.isNotEmpty) {
          if (_isMain(slot)) {
            final kind = kinds.isEmpty ? null : kinds[mainIndex % kinds.length];
            // Both: lunch one day and dinner the next as a recipe (the
            // other main of the day a plate of foods).
            final mainOfDay = mainSlots.indexOf(slot);
            if (kind == ProteinKind.egg && eggMainsLeft > 0) eggMainsLeft--;
            if (onlyRecipes || (dayIndex + mainOfDay).isEven) {
              recipe =
                  pickRecipe(
                    dishes.where(
                      (r) =>
                          r.meals.contains(slot.baseType.name) &&
                          r.kind != null &&
                          (kind == null || r.kind == kind),
                    ),
                    dayIndex,
                    main: true,
                  ) ??
                  // Recipes only: another protein rather than no recipe.
                  (onlyRecipes
                      ? pickRecipe(
                          dishes.where(
                            (r) =>
                                r.meals.contains(slot.baseType.name) &&
                                r.kind != null,
                          ),
                          dayIndex,
                          main: true,
                        )
                      : null);
            }
          } else if (slot.baseType == IntakeTypeEntity.breakfast &&
              (onlyRecipes || dayIndex.isOdd)) {
            recipe = pickRecipe(
              dishes.where((r) => r.meals.contains('breakfast')),
              dayIndex,
            );
          } else if (onlyRecipes && slot.baseType == IntakeTypeEntity.snack) {
            recipe = pickRecipe(
              dishes.where(
                (r) => r.meals.contains('snack') || r.meals.contains('dessert'),
              ),
              dayIndex,
            );
          }
        }
        if (leftovers) {
          // Cooked twice the amount last night: the same dish again.
          foods.addAll(lastDinner);
          dish = options.leftoversLabel;
          lastDinner = null;
        } else if (recipe != null) {
          // EatPoint: a whole recipe, fitted to the meal's points.
          if (_isMain(slot)) mainIndex++;
          foods.add(food(recipe.dish));
          dish = recipe.name;
          // A dish with hardly any carbohydrate (an omelette, prawns in
          // garlic) gets bread or a starch beside it, so the meal's carb
          // points are not left empty.
          final profile = recipe.dish.meal.nutriments.pointsProfile;
          if (profile != null && profile.carbShare < 0.2) {
            bool isBread(GenFood f) =>
                f.conceptId == 'bread_slice' || f.conceptId == 'baguette';
            final side = _isMain(slot)
                ? pick((f) => _isStarch(f) && fresh(f), group: 'starch') ??
                      pick(_isStarch, group: 'starch')
                : pick((f) => isBread(f) && fresh(f), group: 'grain') ??
                      pick(
                        (f) => f.has('fruit') && !f.has('fat') && fresh(f),
                        group: 'fruit',
                      );
            if (side != null) foods.add(food(side));
          }
        } else if (_isMain(slot)) {
          final kind = kinds.isEmpty ? null : kinds[mainIndex % kinds.length];
          mainIndex++;
          final protein = kind == null
              ? pick((f) => f.has('protein') && !f.has('dairy'))
              : pick(
                  (f) => _isProteinKind(f, kind),
                  group: 'protein:${kind.name}',
                );
          if (protein != null) foods.add(food(protein));
          if (kind != ProteinKind.legume) {
            final wholegrain = random.nextDouble() < 0.65;
            // Not eaten today or yesterday first, wholegrain or not.
            final starch =
                pick(
                  (f) =>
                      _isStarch(f) &&
                      f.has('wholegrain') == wholegrain &&
                      fresh(f),
                  group: 'starch',
                ) ??
                pick((f) => _isStarch(f) && fresh(f), group: 'starch') ??
                pick(
                  (f) => _isStarch(f) && f.has('wholegrain') == wholegrain,
                  group: 'starch',
                ) ??
                pick(_isStarch, group: 'starch');
            if (starch != null) foods.add(food(starch));
          }
          final veg = pick(
            (f) => f.has('veg') && !f.has('legume') && !f.has('carb'),
            group: 'veg',
          );
          if (veg != null) {
            foods.add(
              food(veg, veg.conceptId == 'lettuce' ? saladGrams : vegGrams),
            );
          }
          final oil = pick(
            (f) => f.conceptId == 'olive_oil',
            preferOwn: false,
            varied: false,
          );
          if (oil != null) foods.add(food(oil, oilGrams));
        } else if (slot.baseType == IntakeTypeEntity.breakfast) {
          bool isGrain(GenFood f) =>
              f.conceptId == 'bread_slice' ||
              f.conceptId == 'oats' ||
              f.conceptId == 'baguette' ||
              f.conceptId == 'rice_cake';
          final grain =
              pick((f) => isGrain(f) && fresh(f), group: 'grain') ??
              pick(isGrain, group: 'grain');
          if (grain != null) foods.add(food(grain));
          bool isDrink(GenFood f) => options.effectiveDiet == DietStyle.vegan
              ? f.conceptId == 'plant_milk'
              : f.conceptId == 'milk' || f.conceptId == 'yogurt';
          final drink =
              pick((f) => isDrink(f) && fresh(f), group: 'breakfast-drink') ??
              pick(isDrink, group: 'breakfast-drink');
          if (drink != null) {
            foods.add(
              food(drink, drink.conceptId == 'yogurt' ? yogurtGrams : milkMl),
            );
          }
          // The fat of breakfast, left to fit the meal's fat points: oil
          // (or avocado) on bread, nuts or seeds with oats, peanut butter on
          // rice cakes.
          final bread =
              grain != null &&
              (grain.conceptId == 'bread_slice' ||
                  grain.conceptId == 'baguette');
          final fat = bread
              ? pick(
                  (f) =>
                      f.conceptId == 'olive_oil' ||
                      f.conceptId == 'avocado' && fresh(f),
                  preferOwn: false,
                  varied: false,
                )
              : grain?.conceptId == 'rice_cake'
              ? pick((f) => f.conceptId == 'peanut_butter')
              : pick((f) => f.has('nuts') && f.conceptId != 'peanut_butter');
          if (fat != null) {
            // Nuts by the handful; oil, avocado and peanut butter fit.
            foods.add(
              food(
                fat,
                fat.has('nuts') && fat.conceptId != 'peanut_butter'
                    ? nutsGrams + 5
                    : null,
              ),
            );
          }
          if (bread && random.nextBool()) {
            final tomato = pick((f) => f.conceptId == 'tomato' && fresh(f));
            if (tomato != null) foods.add(food(tomato, 60));
          }
          final fruit = pick(
            (f) => f.has('fruit') && !f.has('fat'),
            group: 'fruit',
          );
          if (fruit != null) foods.add(food(fruit, portionGrams(fruit, 120)));
        } else {
          // Snack: a sandwich, or fruit with yogurt and nuts, alternating;
          // the bread, filling, yogurt and nuts fit the meal's points.
          // EatPoint: no sandwich when the bread was eaten today or yesterday.
          final bread = (snackIndex++).isOdd
              ? pick(
                  (f) =>
                      (f.conceptId == 'bread_slice' ||
                          f.conceptId == 'baguette') &&
                      fresh(f),
                )
              : null;
          final sandwich = bread != null;
          if (sandwich) {
            foods.add(food(bread));
            final filling = pick(
              (f) => options.effectiveDiet == DietStyle.vegan
                  ? f.conceptId == 'chickpeas' && f.name.contains('ummus') ||
                        f.conceptId == 'peanut_butter'
                  : f.conceptId == 'turkey_breast' ||
                        f.conceptId == 'ham' ||
                        f.conceptId == 'cheese_slice' ||
                        f.conceptId == 'fresh_cheese' ||
                        f.conceptId == 'tuna_can',
              group: 'filling',
            );
            if (filling != null) foods.add(food(filling));
            final tomato = pick((f) => f.conceptId == 'tomato' && fresh(f));
            if (tomato != null) foods.add(food(tomato, 60));
          } else {
            final fruit = pick(
              (f) => f.has('fruit') && !f.has('fat'),
              group: 'fruit',
            );
            if (fruit != null) foods.add(food(fruit, portionGrams(fruit, 120)));
            // Optional parts of the snack only when not eaten lately.
            final dairy = options.effectiveDiet == DietStyle.vegan
                ? pick(
                    (f) => f.conceptId == 'plant_milk' && fresh(f),
                    group: 'snack-dairy',
                  )
                : pick(
                    (f) => f.conceptId == 'yogurt' && fresh(f),
                    group: 'snack-dairy',
                  );
            if (dairy != null) {
              foods.add(
                food(dairy, dairy.conceptId == 'yogurt' ? yogurtGrams : milkMl),
              );
            }
            // Oats fill the rest of the snack's points.
            final oats = pick((f) => f.conceptId == 'oats' && fresh(f));
            if (oats != null) foods.add(food(oats));
            final nuts = pick(
              (f) => f.has('nuts') && f.conceptId != 'peanut_butter',
              group: 'nuts',
            );
            if (nuts != null) foods.add(food(nuts, nutsGrams));
          }
        }
        // Fixed foods no part of the meal took: added as they are.
        for (final fx in slotFixed) {
          named[fx.food.name] = fx.food;
          fixedGrams[fx.food.name] = fx.grams;
          foods.add(food(fx.food, fx.grams));
        }
        slotFixed = const [];
        for (final f in foods) {
          if (named[f.name]?.conceptId != 'olive_oil') {
            dayFoods.last.add(f.name);
          }
        }
        if (foods.isNotEmpty) {
          meals.add(
            ImportedMeal(label: nameOf(slot), dish: dish, foods: foods),
          );
          if (_isMain(slot)) {
            previousMeal = {for (final f in foods) f.name};
          }
          if (slot.baseType == IntakeTypeEntity.dinner && !leftovers) {
            lastDinner = List.of(foods);
          }
        }
      }
      days.add(ImportedDay(date: date, meals: meals));
    }
    return GeneratedMenu(ImportedMenu(days), named);
  }

  static bool _isMain(MealSlot slot) =>
      slot.baseType == IntakeTypeEntity.lunch ||
      slot.baseType == IntakeTypeEntity.dinner;

  static bool _isStarch(GenFood f) =>
      f.has('carb') &&
      !f.has('legume') &&
      !f.has('sweet') &&
      !f.has('fruit') &&
      !f.has('veg') &&
      f.conceptId != 'rice_cake' &&
      f.conceptId != 'biscuit' &&
      f.conceptId != 'oats';

  /// Whether [f] is a food of protein [kind].
  static bool isProteinKind(GenFood f, ProteinKind kind) =>
      _isProteinKind(f, kind);

  /// Whether [f] fits [diet], with no exclusions.
  static bool allowedFor(GenFood f, DietStyle diet) =>
      _allowed(f, MenuGeneratorOptions(days: const [], diet: diet));

  /// Reorders each week's [kinds] so the same kind doesn't come back within
  /// [window] main meals (today and yesterday) where another can, then
  /// within fewer, keeping the order otherwise (perishables first).
  static void _spread(
    List<ProteinKind> kinds,
    List<int> weeks, {
    int window = 3,
    bool perishable = false,
  }) {
    var start = 0;
    for (final count in weeks) {
      final end = math.min(start + count, kinds.length);
      final pool = kinds.sublist(start, end);
      final out = <ProteinKind>[];
      while (pool.isNotEmpty) {
        bool clashes(ProteinKind k, int back) =>
            out.length >= back && out[out.length - back] == k;
        bool clear(ProteinKind k, int upTo) {
          for (var b = 1; b <= upTo; b++) {
            if (clashes(k, b)) return false;
          }
          return true;
        }

        // EatPoint: among the kinds that are clear, the one with the most
        // meals still to place, so none bunches up at the end of the week
        // (and, with [perishable], fresher kinds a little earlier).
        int best(bool Function(ProteinKind) ok) {
          var at = -1;
          var top = double.negativeInfinity;
          for (var j = 0; j < pool.length; j++) {
            final k = pool[j];
            if (!ok(k)) continue;
            final left = pool.where((x) => x == k).length.toDouble();
            final score =
                left - (perishable ? 0.6 * perishability(k) : 0) - j * 0.001;
            if (score > top) {
              top = score;
              at = j;
            }
          }
          return at;
        }

        var i = -1;
        for (var w = window; w >= 1 && i < 0; w--) {
          i = best((k) => clear(k, w));
        }
        if (i < 0) {
          // Every kind left was just served: the one served longest ago.
          int since(ProteinKind k) {
            final last = out.lastIndexOf(k);
            return last < 0 ? out.length + 1 : out.length - last;
          }

          i = 0;
          for (var j = 1; j < pool.length; j++) {
            if (since(pool[j]) > since(pool[i])) i = j;
          }
        }
        out.add(pool.removeAt(i));
      }
      kinds.setRange(start, end, out);
      start = end;
    }
  }

  /// How soon a kind of protein should be eaten after shopping: fresh fish
  /// first, then fresh meat, then eggs and tofu, then pulses.
  static int perishability(ProteinKind kind) => switch (kind) {
    ProteinKind.oilyFish || ProteinKind.whiteFish => 0,
    ProteinKind.poultry || ProteinKind.redMeat || ProteinKind.pork => 1,
    ProteinKind.egg || ProteinKind.tofu => 2,
    ProteinKind.legume => 3,
  };

  /// Orders each week of [kinds] ([weeks] gives how many main meals each
  /// week cooks) so the most perishable come first, keeping the week's mix.
  /// EatPoint: loosely, so the kinds still mix and can be spread apart:
  /// each kind's place is its perishability give or take a step.
  static void _perishablesFirst(
    List<ProteinKind> kinds,
    List<int> weeks,
    math.Random random,
  ) {
    var start = 0;
    for (final count in weeks) {
      final end = math.min(start + count, kinds.length);
      if (end <= start) break;
      final keyed = [
        for (final k in kinds.sublist(start, end))
          (k, perishability(k) + random.nextDouble() * 1.6),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      kinds.setRange(start, end, [for (final (k, _) in keyed) k]);
      start = end;
    }
  }

  static bool _isProteinKind(GenFood f, ProteinKind kind) {
    switch (kind) {
      case ProteinKind.oilyFish:
        return f.has('oily_fish');
      case ProteinKind.whiteFish:
        return f.has('fish') && !f.has('oily_fish');
      case ProteinKind.legume:
        return f.has('legume') && f.conceptId != 'peas';
      case ProteinKind.egg:
        return f.conceptId == 'egg';
      case ProteinKind.poultry:
        return f.conceptId == 'chicken_breast' ||
            f.conceptId == 'chicken_thigh' ||
            f.conceptId == 'turkey_breast';
      case ProteinKind.redMeat:
        return f.conceptId == 'beef_steak' || f.conceptId == 'minced_meat';
      case ProteinKind.pork:
        return f.conceptId == 'pork_loin';
      case ProteinKind.tofu:
        return f.conceptId == 'tofu';
    }
  }

  /// Foods the diet and the exclusions allow.
  static bool _allowed(GenFood f, MenuGeneratorOptions o) {
    final name = FoodKnowledge.fold(f.checkText);
    for (final word in o.excluded) {
      final w = FoodKnowledge.fold(word);
      if (w.isNotEmpty && name.contains(w)) return false;
    }
    // EatPoint: a whole dish, by what it contains and claims.
    final facts = f.facts;
    if (facts != null) {
      final labels = facts.labels;
      final c = facts.contains;
      final hasMeat =
          c.contains(DietTrait.meat) ||
          c.contains(DietTrait.pork) ||
          c.contains(DietTrait.beef) ||
          c.contains(DietTrait.gelatin);
      return switch (o.effectiveDiet) {
        DietStyle.omnivore => true,
        DietStyle.pescatarian => !hasMeat,
        DietStyle.vegetarian =>
          labels.contains(FoodLabel.vegetarian) ||
              labels.contains(FoodLabel.vegan),
        DietStyle.vegan => labels.contains(FoodLabel.vegan),
      };
    }
    if (f.has('processed_meat') || f.has('sweet')) return false;
    final meat =
        f.has('b12') &&
        f.has('protein') &&
        !f.has('fish') &&
        f.conceptId != 'egg' &&
        !f.has('dairy');
    switch (o.effectiveDiet) {
      case DietStyle.omnivore:
        return true;
      case DietStyle.pescatarian:
        return !meat;
      case DietStyle.vegetarian:
        return !meat && !f.has('fish');
      case DietStyle.vegan:
        return !meat &&
            !f.has('fish') &&
            f.conceptId != 'egg' &&
            !(f.has('dairy') && f.conceptId != 'plant_milk') &&
            f.conceptId != 'honey' &&
            f.conceptId != 'butter';
    }
  }

  /// [count] protein kinds following [pattern] (per 14 meals), shuffled
  /// so the same kind is not served twice in a row. Kinds with no food in
  /// [available] are left out.
  static List<ProteinKind> _proteinSchedule(
    Map<ProteinKind, int> pattern,
    int count,
    math.Random random, {
    required Set<ProteinKind> available,
  }) {
    final usable = {
      for (final e in pattern.entries)
        if (available.contains(e.key)) e.key: e.value,
    };
    if (usable.isEmpty || count == 0) return const [];
    final total = usable.values.fold(0, (a, b) => a + b);
    // Largest-remainder share of [count] meals.
    final ideal = {
      for (final e in usable.entries) e.key: count * e.value / total,
    };
    final counts = {for (final e in ideal.entries) e.key: e.value.floor()};
    var left = count - counts.values.fold(0, (a, b) => a + b);
    final byRemainder = ideal.keys.toList()
      ..sort(
        (a, b) => (ideal[b]! - counts[b]!).compareTo(ideal[a]! - counts[a]!),
      );
    for (final k in byRemainder) {
      if (left <= 0) break;
      counts[k] = counts[k]! + 1;
      left--;
    }
    final list = [
      for (final e in counts.entries) ...List.filled(e.value, e.key),
    ]..shuffle(random);
    // Separate neighbours of the same kind where a swap allows it.
    for (var i = 1; i < list.length; i++) {
      if (list[i] != list[i - 1]) continue;
      for (var j = i + 1; j < list.length; j++) {
        if (list[j] != list[i] &&
            (j + 1 >= list.length || list[j + 1] != list[i]) &&
            list[j - 1] != list[i]) {
          final t = list[i];
          list[i] = list[j];
          list[j] = t;
          break;
        }
      }
    }
    return list;
  }
}
