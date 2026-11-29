import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/label_scan/data/remote_nutrition_extractor.dart';
import 'package:opennutritracker/features/menu_import/data/menu_food_matcher.dart';
import 'package:opennutritracker/features/menu_import/data/remote_menu_extractor.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_recipe.dart';
import 'package:opennutritracker/features/points/presentation/points_format.dart';
import 'package:opennutritracker/features/recipes/domain/ai_recipe.dart';
import 'package:opennutritracker/features/recipes/domain/recipe_macro_fit.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/macro_fit_sheet.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/recipe_time_meter.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/ai_assist_dialog.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Where the recipe comes from.
enum AiRecipeSource { text, photo, idea }

/// What the idea asks for, besides the user's words.
enum AiRecipeWish { quick, vegan, vegetarian, protein, light }

/// EatPoint: a recipe with AI. The AI reads one (pasted text, a recipe
/// page's link, a photo of a book or a screen) or writes one to an idea;
/// each ingredient is then found among the user's foods and the food
/// databases (or the AI's estimate), and the recipe opens in the editor,
/// with servings, times and method, to check and save.
class AiRecipeScreen extends StatefulWidget {
  /// Injected by tests.
  final RemoteMenuExtractor? extractor;
  final MenuFoodMatcher? matcher;
  final http.Client? client;

  const AiRecipeScreen({super.key, this.extractor, this.matcher, this.client});

  @override
  State<AiRecipeScreen> createState() => _AiRecipeScreenState();
}

class _AiRecipeScreenState extends State<AiRecipeScreen> {
  final _text = TextEditingController();
  AiRecipeSource _source = AiRecipeSource.text;
  final Set<AiRecipeWish> _wishes = {};
  int _servings = 2;
  String? _photoPath;

  bool? _aiAvailable;
  bool _busy = false;
  String? _status;
  String? _error;

  ImportedRecipe? _recipe;
  List<MatchedFood> _matches = const [];

  /// EatPoint: the amount of each ingredient as the user leaves it (the
  /// one read, typed in, or fitted to a meal's macros).
  List<double?> _grams = const [];
  MacroFitTarget? _fitted;

  @override
  void initState() {
    super.initState();
    _checkAi();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _checkAi() async {
    if (widget.extractor != null) {
      setState(() => _aiAvailable = true);
      return;
    }
    var available = false;
    if (locator.isRegistered<AiCredentialStorage>()) {
      try {
        available =
            await locator<AiCredentialStorage>().readSelection() != null;
      } catch (_) {}
    }
    if (mounted) setState(() => _aiAvailable = available);
  }

  Future<void> _setUpAi() async {
    if (!locator.isRegistered<AiCredentialStorage>()) return;
    await AiAssistDialog.show(context, locator<AiCredentialStorage>());
    await _checkAi();
  }

  RemoteMenuExtractor get _extractor =>
      widget.extractor ??
      RemoteMenuExtractor(
        widget.client ?? http.Client(),
        locator<AiCredentialStorage>(),
      );

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.trim().isEmpty) return;
    setState(() => _text.text = text.trim());
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2400,
      imageQuality: 90,
    );
    if (picked == null) return;
    setState(() {
      _photoPath = picked.path;
      _error = null;
    });
  }

  bool get _hasInput => switch (_source) {
    AiRecipeSource.text => _text.text.trim().isNotEmpty,
    AiRecipeSource.photo => _photoPath != null,
    AiRecipeSource.idea => _text.text.trim().isNotEmpty || _wishes.isNotEmpty,
  };

  /// A link alone in the box: its page is read instead.
  static Uri? _link(String text) {
    final t = text.trim();
    if (t.contains(RegExp(r'\s'))) return null;
    final uri = Uri.tryParse(t);
    return uri != null &&
            (uri.scheme == 'https' || uri.scheme == 'http') &&
            uri.host.isNotEmpty
        ? uri
        : null;
  }

  String _brief() {
    final parts = [
      _text.text.trim(),
      'For $_servings servings.',
      for (final w in _wishes)
        switch (w) {
          AiRecipeWish.quick => 'Ready in 20 minutes or less.',
          AiRecipeWish.vegan => 'Vegan.',
          AiRecipeWish.vegetarian => 'Vegetarian.',
          AiRecipeWish.protein => 'High in protein.',
          AiRecipeWish.light => 'Light, low in calories.',
        },
    ];
    return parts.where((p) => p.isNotEmpty).join(' ');
  }

  Future<bool> _confirm() async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.menuImportAiConfirmTitle),
        content: Text(s.aiRecipeConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.dialogCancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.menuImportAiConfirmSend),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _create() async {
    final s = S.of(context);
    if (!_hasInput || _busy) return;
    if (!await _confirm() || !mounted) return;
    final languageCode = Localizations.localeOf(context).languageCode;
    final language = AiRecipe.languageName(languageCode);
    setState(() {
      _busy = true;
      _error = null;
      _recipe = null;
      _status = s.aiRecipeWorking;
    });
    try {
      final ImportedRecipe recipe;
      switch (_source) {
        case AiRecipeSource.photo:
          recipe = await _extractor.recipeFromPhoto(_photoPath!, language);
        case AiRecipeSource.idea:
          recipe = await _extractor.recipeFromIdea(_brief(), language);
        case AiRecipeSource.text:
          var text = _text.text.trim();
          if (_link(text) case final url?) {
            final page = await _fetch(url);
            if (page == null) {
              if (mounted) {
                setState(() {
                  _busy = false;
                  _error = s.aiRecipeLinkFailed;
                });
              }
              return;
            }
            text = 'Page $url:\n$page';
          }
          recipe = await _extractor.recipeFromText(text, language);
      }
      if (!mounted) return;
      setState(() => _status = s.aiRecipeMatching);
      final matcher =
          widget.matcher ?? MenuFoodMatcher(languageCode: languageCode);
      final matches = <MatchedFood>[
        for (final food in recipe.ingredients) await matcher.match(food),
      ];
      if (!mounted) return;
      setState(() {
        _recipe = recipe;
        _matches = matches;
        _grams = [for (final m in matches) m.source.amount];
        _fitted = null;
        _busy = false;
      });
    } on RemoteExtractionException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.failure == RemoteExtractionFailure.network
            ? s.menuImportAiNetworkError
            : s.menuImportAiBadAnswer;
      });
    }
  }

  Future<String?> _fetch(Uri url) async {
    try {
      final response = await (widget.client ?? http.Client())
          .get(url, headers: {'user-agent': 'Mozilla/5.0 (EatPoint)'})
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return null;
      final text = AiRecipe.pageText(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
      return text.trim().isEmpty ? null : text;
    } catch (_) {
      return null;
    }
  }

  Future<void> _review() async {
    final recipe = _recipe;
    if (recipe == null) return;
    final s = S.of(context);
    final draft = AiRecipe.draft(
      recipe,
      _matches,
      toTasteLabel: s.recipeToTasteLine,
      grams: _grams,
    );
    final started = DateTime.now();
    await Navigator.of(context).pushNamed(
      NavigationOptions.recipeBuilderRoute,
      arguments: RecipeBuilderArguments(existing: draft),
    );
    if (!mounted || !locator.isRegistered<RecipeRepository>()) return;
    // Saved: back to the recipes.
    final saved = locator<RecipeRepository>().getAllRecipes().any(
      (r) => !r.updatedAt.isBefore(started),
    );
    if (saved) Navigator.of(context).pop(true);
  }

  /// The weighed, matched ingredients: index, grams and points per 100 g.
  List<(int, double, MacroPoints)> _weighed() => [
    for (var i = 0; i < _matches.length; i++)
      if (_matches[i].meal case final meal?)
        if (i < _grams.length && (_grams[i] ?? 0) > 0)
          (i, _grams[i]!, meal.nutriments.macroPointsFor(100)),
  ];

  MacroPoints _serving() {
    final rows = _weighed();
    return RecipeMacroFit.perServing(
      [for (final r in rows) r.$2],
      [for (final r in rows) r.$3],
      _recipe?.servings ?? 1,
    );
  }

  Future<void> _editAmount(int index) async {
    final value = await showDialog<double>(
      context: context,
      builder: (_) => _AmountDialog(
        title: S.of(context).recipeAmountTitle(_matches[index].source.name),
        grams: _grams[index] ?? 0,
      ),
    );
    if (value == null || value <= 0 || !mounted) return;
    setState(() => _grams = [..._grams]..[index] = value);
  }

  /// EatPoint: amounts that make one serving fit a meal's macros.
  Future<void> _fitMacros() async {
    final target = await MacroFitSheet.show(context);
    if (target == null || !mounted) return;
    final rows = _weighed();
    final fitted = RecipeMacroFit.fit(
      grams: [for (final r in rows) r.$2],
      per100: [for (final r in rows) r.$3],
      servings: _recipe?.servings ?? 1,
      target: target.points,
    );
    setState(() {
      final next = [..._grams];
      for (var k = 0; k < rows.length; k++) {
        next[rows[k].$1] = fitted[k];
      }
      _grams = next;
      _fitted = target;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(S.of(context).recipeFitDone(target.label))),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.aiRecipeTitle)),
      body: switch (_aiAvailable) {
        null => const Center(child: CircularProgressIndicator()),
        false => _notSet(context),
        true => ListView(
          padding: const EdgeInsets.all(Dimens.spacing16),
          children: [
            ..._input(context),
            const SizedBox(height: Dimens.spacing16),
            Semantics(
              identifier: 'ai-recipe-create',
              child: FilledButton.icon(
                onPressed: _hasInput && !_busy ? _create : null,
                icon: const Icon(Icons.auto_awesome),
                label: Text(s.aiRecipeCreate),
              ),
            ),
            if (_busy) ...[
              const SizedBox(height: Dimens.spacing24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: Dimens.spacing12),
              Text(_status ?? '', textAlign: TextAlign.center),
            ],
            if (_error != null) ...[
              const SizedBox(height: Dimens.spacing16),
              Text(
                _error!,
                key: const ValueKey('ai-recipe-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_recipe != null && !_busy) ..._result(context, _recipe!),
          ],
        ),
      },
    );
  }

  Widget _notSet(BuildContext context) {
    final s = S.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimens.spacing32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: Dimens.spacing16),
            Text(s.aiRecipeNotSet, textAlign: TextAlign.center),
            const SizedBox(height: Dimens.spacing16),
            Semantics(
              identifier: 'ai-recipe-set-up',
              child: FilledButton(
                onPressed: _setUpAi,
                child: Text(s.aiRecipeSetUp),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _input(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return [
      Text(s.aiRecipeIntro, style: theme.textTheme.bodyMedium),
      const SizedBox(height: Dimens.spacing12),
      Semantics(
        identifier: 'ai-recipe-source',
        child: SegmentedButton<AiRecipeSource>(
          segments: [
            ButtonSegment(
              value: AiRecipeSource.text,
              icon: const Icon(Icons.notes),
              label: Text(s.aiRecipeModeText),
            ),
            ButtonSegment(
              value: AiRecipeSource.photo,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(s.aiRecipeModePhoto),
            ),
            ButtonSegment(
              value: AiRecipeSource.idea,
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(s.aiRecipeModeIdea),
            ),
          ],
          selected: {_source},
          onSelectionChanged: (v) => setState(() {
            _source = v.first;
            _error = null;
          }),
        ),
      ),
      const SizedBox(height: Dimens.spacing16),
      ...switch (_source) {
        AiRecipeSource.text => [
          Semantics(
            identifier: 'ai-recipe-text',
            child: TextField(
              controller: _text,
              minLines: 5,
              maxLines: 12,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: s.aiRecipeTextHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: _paste,
              icon: const Icon(Icons.content_paste),
              label: Text(s.aiRecipePaste),
            ),
          ),
        ],
        AiRecipeSource.photo => [
          if (_photoPath != null) ...[
            ClipRRect(
              borderRadius: Dimens.borderRadiusM,
              child: Image.file(
                File(_photoPath!),
                height: 220,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox(height: 0),
              ),
            ),
            const SizedBox(height: Dimens.spacing12),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(s.aiRecipeCamera),
                ),
              ),
              const SizedBox(width: Dimens.spacing12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(s.aiRecipeGallery),
                ),
              ),
            ],
          ),
        ],
        AiRecipeSource.idea => [
          Semantics(
            identifier: 'ai-recipe-idea',
            child: TextField(
              controller: _text,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: s.aiRecipeIdeaHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: Dimens.spacing12),
          Wrap(
            spacing: Dimens.spacing8,
            runSpacing: Dimens.spacing4,
            children: [
              for (final w in AiRecipeWish.values)
                Semantics(
                  identifier: 'ai-recipe-wish-${w.name}',
                  child: FilterChip(
                    label: Text(switch (w) {
                      AiRecipeWish.quick => s.aiRecipeWishQuick,
                      AiRecipeWish.vegan => s.recipeFilterVegan,
                      AiRecipeWish.vegetarian => s.recipeFilterVegetarian,
                      AiRecipeWish.protein => s.aiRecipeWishProtein,
                      AiRecipeWish.light => s.aiRecipeWishLight,
                    }),
                    selected: _wishes.contains(w),
                    onSelected: (on) =>
                        setState(() => on ? _wishes.add(w) : _wishes.remove(w)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Dimens.spacing8),
          Row(
            children: [
              Expanded(child: Text(s.recipeServingsShort)),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _servings > 1
                    ? () => setState(() => _servings--)
                    : null,
              ),
              Text('$_servings', style: theme.textTheme.titleMedium),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: _servings < 12
                    ? () => setState(() => _servings++)
                    : null,
              ),
            ],
          ),
        ],
      },
    ];
  }

  List<Widget> _result(BuildContext context, ImportedRecipe recipe) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final format = PointsFormat.of(context);
    // Not found, or with no amount: left out of the draft.
    final missing = _matches
        .where((m) => m.meal == null || m.source.amount == null)
        .length;
    return [
      const SizedBox(height: Dimens.spacing24),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                recipe.name,
                key: const ValueKey('ai-recipe-name'),
                style: theme.textTheme.titleLarge,
              ),
              if (recipe.description != null) ...[
                const SizedBox(height: Dimens.spacing4),
                Text(recipe.description!, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: Dimens.spacing12),
              if (recipe.prepMinutes != null || recipe.cookMinutes != null)
                RecipeTimeMeter(
                  prepMinutes: recipe.prepMinutes,
                  cookMinutes: recipe.cookMinutes,
                  restMinutes: recipe.restMinutes ?? 0,
                ),
              const SizedBox(height: Dimens.spacing8),
              Text(
                [
                  if (recipe.servings != null)
                    '${s.recipeServingsShort}: ${recipe.servings}',
                  s.aiRecipeSteps('${recipe.steps.length}'),
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              const Divider(height: Dimens.spacing24),
              Text(
                s.aiRecipeTapAmount,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              for (var i = 0; i < _matches.length; i++)
                _matchRow(context, i, format),
              const SizedBox(height: Dimens.spacing8),
              Text(
                _fitted == null
                    ? '${s.recipePerServingTitle}: '
                          '${format.points(_serving().total)} ${s.pointsShort}'
                    : s.recipeServingVsBudget(
                        format.points(_serving().total),
                        format.points(_fitted!.points.total),
                      ),
                key: const ValueKey('ai-recipe-serving'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  identifier: 'ai-recipe-fit',
                  child: TextButton.icon(
                    onPressed: _weighed().isEmpty ? null : _fitMacros,
                    icon: const Icon(Icons.tune),
                    label: Text(s.recipeFitMacros),
                  ),
                ),
              ),
              if (recipe.toTaste.isNotEmpty) ...[
                const SizedBox(height: Dimens.spacing8),
                Text(
                  s.recipeToTasteLine(recipe.toTaste.join(', ')),
                  style: theme.textTheme.bodySmall,
                ),
              ],
              if (missing > 0) ...[
                const SizedBox(height: Dimens.spacing8),
                Text(
                  s.aiRecipeMissing('$missing'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: Dimens.spacing16),
      Semantics(
        identifier: 'ai-recipe-review',
        child: FilledButton.icon(
          onPressed: _review,
          icon: const Icon(Icons.edit_note),
          label: Text(s.aiRecipeReview),
        ),
      ),
      const SizedBox(height: Dimens.spacing8),
      OutlinedButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.refresh),
        label: Text(s.aiRecipeAgain),
      ),
      const SizedBox(height: Dimens.spacing32),
    ];
  }

  Widget _matchRow(BuildContext context, int index, PointsFormat format) {
    final m = _matches[index];
    final s = S.of(context);
    final theme = Theme.of(context);
    final (icon, colour, label) = switch (m.origin) {
      MatchOrigin.mine => (
        Icons.person,
        theme.colorScheme.primary,
        s.aiRecipeFoundMine,
      ),
      MatchOrigin.database => (
        Icons.storage,
        theme.colorScheme.primary,
        s.aiRecipeFoundDb,
      ),
      MatchOrigin.estimate => (
        Icons.auto_awesome,
        Colors.orange.shade700,
        s.aiRecipeFoundEstimate,
      ),
      MatchOrigin.none => (
        Icons.help_outline,
        theme.colorScheme.error,
        s.aiRecipeNotFound,
      ),
    };
    final grams = index < _grams.length ? _grams[index] : m.source.amount;
    final matched = m.meal?.name;
    return Semantics(
      identifier: 'ai-recipe-row-$index',
      button: true,
      child: InkWell(
        onTap: m.meal == null ? null : () => _editAmount(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tooltip(
                message: label,
                child: Icon(icon, size: 18, color: colour),
              ),
              const SizedBox(width: Dimens.spacing12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.source.name, style: theme.textTheme.bodyLarge),
                    Text(
                      matched != null && matched != m.source.name
                          ? '$label · $matched'
                          : label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: colour),
                    ),
                  ],
                ),
              ),
              Text(
                grams == null
                    ? '–'
                    : '${format.grams(grams.roundToDouble())} g',
                style: theme.textTheme.bodyMedium,
              ),
              if (m.meal != null)
                Icon(Icons.edit_outlined, size: 16, color: theme.hintColor),
            ],
          ),
        ),
      ),
    );
  }
}

/// EatPoint: the grams of one ingredient. Owns its text field, so the
/// field outlives the dialog's closing animation.
class _AmountDialog extends StatefulWidget {
  final String title;
  final double grams;

  const _AmountDialog({required this.title, required this.grams});

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  late final _controller = TextEditingController(
    text: widget.grams.round().toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Semantics(
        identifier: 'ai-recipe-amount-field',
        child: TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'g'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(material.cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            PointsFormat.parse(_controller.text.trim()),
          ),
          child: Text(material.okButtonLabel),
        ),
      ],
    );
  }
}
